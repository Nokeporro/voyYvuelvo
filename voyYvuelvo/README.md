# Backend de Voy y Vuelvo

Java 25, Spring Boot, Spring Cloud Gateway, Eureka y MySQL. El despliegue predeterminado utiliza exactamente tres contenedores: frontend, backend y MySQL.

La [instalación completa](../README.md) explica los pasos desde una descarga limpia. Antes de usar Compose copia `.env.example` como `.env` y configura `JWT_SECRET_BASE64` con al menos 32 bytes aleatorios codificados en Base64. No sobrescribas un `.env` existente ni publiques la clave real.

Desde esta carpeta:

```powershell
docker compose config --quiet
docker compose up -d --build --remove-orphans
docker compose ps
docker compose logs --tail 80 backend
```

El Gateway publica 8080; Eureka 8761 y MySQL 3306. Los cinco microservicios son accesibles internamente en Docker y no publican sus puertos en el equipo anfitrión. Consulta el catálogo público en [rutas](http://localhost:8080/api/rutas) y el registro en [Eureka](http://localhost:8761).

El mismo Compose inicia el frontend React en un contenedor Nginx independiente: abre [la web](http://127.0.0.1:5173). Su contexto de compilación es `../frontend`, por lo que ambas carpetas deben estar presentes. No hace falta iniciar Vite para usar la aplicación en Docker. Los servicios esperan a que el chequeo de MySQL indique que está disponible. Consulta la [guía de Docker](../frontend/docs/DOCKER.md) para verificar el proxy y desarrollar con Vite.

## Distribución de los tres contenedores

| Contenedor | Responsabilidad |
| --- | --- |
| `frontend` | React compilado y servido por Nginx en 5173 |
| `backend` | Siete procesos Java: Gateway, Eureka y los cinco servicios de dominio |
| `mysql` | Las mismas bases y el volumen persistente `mysql_data` |

`deployment/backend/Dockerfile` compila los siete módulos. `start-backend.sh` inicia Eureka y después los seis clientes. Si termina cualquiera de los procesos, detiene los demás y el contenedor se reinicia. El healthcheck comprueba los siete servidores antes de iniciar el frontend. Docker gestiona las señales mediante `init: true` y permite hasta 60 segundos para detenerlos.

Los alias de red `api-gateway`, `eureka` y `ms-*` apuntan al contenedor backend, conservando los puertos originales y las comunicaciones HTTP existentes. No se fusionaron las aplicaciones Java ni se cambiaron los endpoints de React. Esta agrupación permite cumplir el requisito de tres contenedores; los servicios Java comparten el reinicio y ya no se escalan de forma independiente en este modo. Cada JVM dispone de un máximo de 384 MiB de heap por defecto; el equipo debe tener memoria suficiente para las siete JVM y MySQL.

### Migrar desde nueve contenedores y conservar datos

Ejecuta los comandos anteriores desde la misma carpeta `voyYvuelvo`, conservando el nombre del proyecto de Compose y la clave de `.env`. `--remove-orphans` retira los contenedores de microservicios anteriores. `mysql_data` conserva su nombre y contenido. No uses `down -v` durante la migración.

### Volver al despliegue anterior

El archivo original se conserva como `docker-compose.microservices.yml`. Para volver a los nueve contenedores, desde la misma carpeta ejecuta:

```powershell
docker compose -f docker-compose.microservices.yml up -d --build --remove-orphans
```

Para administrar esa alternativa usa siempre `-f docker-compose.microservices.yml`. Ambos modos utilizan el mismo proyecto y volumen; se alternan, no se ejecutan simultáneamente sobre las mismas bases. Se mantienen los Dockerfiles individuales para esta alternativa.

```text
infrastructure/api-gateway/     Autenticación, roles, perfiles y entrada HTTP
infrastructure/eureka-server/   Registro de servicios
services/ms-usuario/            Datos personales
services/ms-ruta/               Rutas y cupos
services/ms-equipamiento/       Equipamiento y recomendaciones
services/ms-reserva/            Coordinación de reservas
services/ms-pago/               Estado de pagos
```

Para compilar sin Docker necesitas Java 25. Desde esta carpeta puedes ejecutar `./mvnw.cmd -DskipTests package`. Esa opción compila sin ejecutar pruebas; no demuestra el funcionamiento de las bases ni la red. Para ejecutar las pruebas usa `./mvnw.cmd test` y configura la variable JWT en el entorno cuando se levante el contexto del Gateway.

Consulta la [guía técnica actual](docs/GUIA-BACKEND.md) y la [integración con React](../frontend/docs/INTEGRACION-FRONTEND-BACKEND.md). Los PDF y Word de `docs` son antecedentes de entregas anteriores y no reemplazan estas guías.

`docker compose down` detiene los servicios y conserva el volumen de MySQL. Eliminar el volumen destruye los datos. La configuración MySQL sin contraseña es para desarrollo local; no publiques estos servicios con esa configuración.
