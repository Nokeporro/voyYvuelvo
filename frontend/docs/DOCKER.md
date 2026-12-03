# Ejecutar la aplicación con tres contenedores

El archivo `voyYvuelvo/docker-compose.yml` inicia exactamente tres contenedores. Requiere Docker Desktop con contenedores Linux y las carpetas `frontend` y `voyYvuelvo` una junto a la otra. Node, Java y Maven se ejecutan dentro de las imágenes durante la compilación.

| Contenedor | Contenido | Acceso desde Windows |
| --- | --- | --- |
| `frontend` | React compilado y servido por Nginx | http://127.0.0.1:5173 |
| `backend` | Gateway, Eureka y cinco servicios Java | Gateway en 8080 y Eureka en 8761 |
| `mysql` | Seis esquemas de MySQL con volumen persistente | Puerto 3306 |

Los siete procesos Java conservan sus aplicaciones, puertos, endpoints y reglas de negocio. Comparten un contenedor y se reinician juntos. Esta modalidad agrupa el despliegue; no convierte los módulos Java en una sola aplicación ni permite escalarlos individualmente.

## Configurar e iniciar

Desde `voyYvuelvo`, copia `.env.example` como `.env` únicamente si este último no existe. Configura `JWT_SECRET_BASE64` con al menos 32 bytes aleatorios codificados en Base64. Conserva la clave existente al actualizar el proyecto. No publiques `.env`.

```powershell
docker compose config --quiet
docker compose up -d --build --remove-orphans
docker compose ps
```

La primera compilación descarga imágenes y dependencias. MySQL debe estar disponible antes del backend. El supervisor inicia Eureka y después los seis clientes. El healthcheck comprueba los siete servidores y el frontend espera a que el backend esté saludable. Espera a ver `frontend`, `backend` y `mysql` como los tres servicios en `docker compose ps`.

El archivo `deployment/backend/Dockerfile` compila los siete JAR mediante el reactor de Maven. La compilación de la imagen omite las pruebas Java; una imagen construida no equivale a una suite backend aprobada. `deployment/backend/start-backend.sh` supervisa los procesos y propaga la detención. Si uno termina, detiene el conjunto y Docker reinicia el contenedor. El heap predeterminado es de 384 MiB por JVM y requiere memoria suficiente para siete JVM, MySQL y Docker Desktop.

## Actualizar desde el despliegue de nueve contenedores

Ejecuta el comando anterior desde la misma carpeta y mantén el mismo nombre de proyecto de Compose. `--remove-orphans` retira los contenedores anteriores de Gateway, Eureka y los cinco servicios individuales. Se conserva el volumen `mysql_data` y la clave JWT. No uses `down -v`: eliminaría el volumen.

El cambio detiene brevemente el backend mientras inicia su reemplazo. Las cuentas, perfiles, rutas, reservas y pagos permanecen en sus bases de datos. El frontend mantiene la dirección 5173, el Gateway 8080 y Eureka 8761.

## Comunicación y comprobaciones

El frontend se compila con `VITE_API_URL=/backend`. Nginx reenvía `/backend/` a `http://api-gateway:8080/`. Los alias `api-gateway`, `eureka` y `ms-*` apuntan al contenedor backend, donde cada aplicación escucha en su puerto original. Se conservan las llamadas Feign y WebClient sin modificar el código de negocio. Los puertos de los cinco servicios no se publican en Windows.

Comprueba estas direcciones:

- http://127.0.0.1:5173/healthz: disponibilidad de Nginx.
- http://127.0.0.1:5173/rutas: catálogo de la aplicación.
- http://127.0.0.1:5173/backend/api/rutas: catálogo JSON mediante Nginx y Gateway.
- http://127.0.0.1:5173/backend/auth/perfil: 401 sin JWT.
- http://localhost:8761: Gateway y cinco servicios registrados como UP.
- http://localhost:8080/swagger-ui.html: documentación de los cinco servicios.

Desde `frontend`, con las dependencias instaladas, comprueba la integración:

```powershell
$env:INTEGRATION_API_URL='http://127.0.0.1:5173/backend'
try {
    npm.cmd run test:integration
} finally {
    Remove-Item Env:INTEGRATION_API_URL -ErrorAction SilentlyContinue
}
```

Este comprobador consulta catálogos, detalle, recomendaciones, protección JWT, CORS, Eureka y el HTML de la pantalla de reserva. No crea ni elimina datos de negocio. Un registro o una reserva manual sí escribe en MySQL y debe hacerse con datos de prueba. La confirmación de pago sigue siendo académica, sin cobro bancario.

## Registros y desarrollo

```powershell
docker compose logs --tail 80 backend
docker compose logs --tail 80 frontend
docker compose restart backend
```

Los registros de las siete aplicaciones Java aparecen juntos en `backend`. Reiniciar ese contenedor reinicia las siete. Tras editar código, ejecuta `docker compose up -d --build --remove-orphans`. Docker no incorpora automáticamente los cambios del código fuente a una imagen ya construida.

Para desarrollar con Vite, detén primero el servicio `frontend` con `docker compose stop frontend`. Configura `frontend/.env` con `VITE_API_URL=http://localhost:8080` y ejecuta `npm.cmd run dev` desde `frontend`. Una vez detenido Vite, recupera Nginx con `docker compose up -d frontend`.

Los puertos locales se pueden ajustar con `FRONTEND_PORT`, `BACKEND_PORT`, `EUREKA_PORT` y `MYSQL_PORT`. Cambiar el puerto del frontend requiere ajustar también los orígenes CORS del Gateway si se consulta directamente desde Vite. `BACKEND_JAVA_TOOL_OPTIONS` permite ajustar las opciones de las JVM del contenedor agrupado.

## Volver a los nueve contenedores

El Compose original se conserva en `voyYvuelvo/docker-compose.microservices.yml`. Desde esa carpeta:

```powershell
docker compose -f docker-compose.microservices.yml up -d --build --remove-orphans
docker compose -f docker-compose.microservices.yml ps
```

Para consultar sus logs o detener esa alternativa, usa también `-f docker-compose.microservices.yml`. Los dos modos utilizan el mismo proyecto y volumen de MySQL; se alternan. Los Dockerfiles individuales permanecen disponibles.

`docker compose down` detiene la modalidad de tres contenedores y conserva el volumen. Para volver a iniciarla usa `docker compose up -d`. MySQL sin contraseña se mantiene por compatibilidad con el entorno académico local y necesita otra configuración antes de publicar el sistema en Internet.

## Verificación de esta migración

El 30 de noviembre de 2026 se construyeron las dos imágenes y se verificaron tres contenedores saludables. En una base aislada se comprobaron nueve grupos: catálogos y recomendaciones, registro completo desde el servicio React, login y perfil, renovación JWT, permisos, reserva con equipamiento y descuento de cupos, rechazo de duplicados, CORS y Swagger con acceso a la pantalla React. La reserva y el pago persistieron después de provocar la caída de un proceso y comprobar el reinicio del backend.

Las 105 pruebas de React aprobaron. En el despliegue real aprobaron los seis grupos del comprobador de integración sin escrituras; la consulta autenticada opcional de ese comprobador se omitió. No se crearon cuentas ni reservas de prueba en las bases existentes. Una huella SHA-256 de los datos de los seis esquemas coincidió antes y después de migrar; el volumen siguió siendo `voyyvuelvo_mysql_data`. El entorno de prueba aislado se retiró al terminar. No se ejecutó una suite Java adicional ni una prueba de carga.
