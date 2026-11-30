# Soporte BiblioTech en Microsoft Store

Edición para Windows 10 (2004 en adelante) y Windows 11, en equipos x64. El paquete incluye el logo de BiblioTech y el asistente con la misma configuración de grupo que el instalador web. El usuario lo abre desde Inicio. La primera vez escribe el **Nombre de la empresa o institución**. Si el instalador web guardó un nombre accesible, el formulario lo sugiere para confirmación. Para corregirlo, cerrar el asistente y mantener Mayús al abrir la aplicación. La edición web y la de la tienda pueden generar dos entradas en Inicio. Conviene conservar el canal elegido después de probarlo.

## Alta desde el navegador del Mac

1. Abrí el [portal de desarrolladores de Microsoft Store](https://storedeveloper.microsoft.com/). Iniciá sesión con la cuenta Microsoft que administrarás a largo plazo. Si es tu primera aplicación, completá el registro para publicar aplicaciones de Windows. Para un producto identificado por una marca comercial consultá el requisito de cuenta de empresa de la [política de Microsoft Store](https://learn.microsoft.com/en-us/windows/apps/publish/store-policies-and-code-of-conduct).
2. Entrá en **Aplicaciones y juegos** del Centro de partners. Elegí **Nuevo producto** y después **Aplicación MSIX o PWA**.
3. Escribí **Soporte BiblioTech** y elegí **Comprobar disponibilidad**. Si está disponible, pulsá **Reservar nombre del producto**. [Instrucciones de Microsoft](https://learn.microsoft.com/es-es/windows/apps/publish/publish-your-app/msix/reserve-your-apps-name).
4. Abrí la aplicación y, en **Administración del producto**, elegí **Identidad del producto**. Para compilar, se necesitan los tres valores públicos de la tabla. [Ubicación en el panel](https://learn.microsoft.com/es-es/windows/apps/publish/view-app-identity-details).

| Dato de Partner Center | Variable del repositorio |
|---|---|
| Package/Identity/Name | STORE_IDENTITY_NAME |
| Package/Identity/Publisher | STORE_PUBLISHER |
| Package/Properties/PublisherDisplayName | STORE_PUBLISHER_DISPLAY_NAME |

## Compilación y prueba

En GitHub Actions, **Microsoft Store BiblioTech** compila el piloto con el SDK de Windows y prueba el formulario, el registro del nombre y la solicitud que se entrega al asistente. Empaqueta con MakeAppx, extrae el resultado y compara cada archivo con el original. Para repetir localmente se necesita Windows x64, SDK de Windows 10 u 11, compilador de .NET Framework 4.x, Python, Pillow y 7-Zip en el PATH. Ejecutar `python store/build_msix.py`.

Para preparar el envío, configurar las tres variables públicas, ejecutar el flujo manual sobre main y activar **Usar identidad reservada en Partner Center**. El archivo para presentar queda en el artefacto **bibliotech-msix-x64**. En una compilación local equivalente se usa `python store/build_msix.py --store`. Revisar la versión del manifiesto antes de cada envío. Microsoft firma el paquete que entrega a través de la tienda. El artefacto de piloto con identidad de prueba es para validación técnica.

## Borrador de ficha en español

**Nombre:** Soporte BiblioTech
**Descripción breve:** Recibí asistencia remota de BiblioTech para tu biblioteca o institución.

**Descripción:** Abrí Soporte BiblioTech cuando necesites ayuda con tu equipo. La primera vez ingresás el nombre de tu empresa o institución para que el técnico identifique tu solicitud. Cuando el técnico pide ver o controlar tu escritorio, aparece una solicitud en tu pantalla. Podés rechazarla, aceptarla o recordar al mismo técnico durante cinco minutos mientras el asistente sigue abierto. Para terminar, elegí Salir en el asistente.

**Permiso de escritorio (runFullTrust):** el lanzador abre MeshCentral Assistant como aplicación Win32 con los permisos del usuario actual. El cliente inicia la asistencia desde Inicio y decide si autoriza al técnico. El paquete no instala servicios ni configura el arranque con Windows.

**Soporte y privacidad:** [Soporte BiblioTech](https://bibliotech.com.ar/soporte/) · [Política de privacidad](https://bibliotech.com.ar/politica-de-privacidad/) · [Datos que transmite el asistente](../SIGNING.md#privacidad-y-permisos).

## Antes de publicar

Probar con distribución privada en una PC Windows x64. Instalar desde la tienda, abrir desde Inicio, escribir «Biblioteca de Prueba» y comprobar en la consola que el técnico ve la biblioteca junto al nombre del equipo. Rechazar una solicitud, aceptar la siguiente, comprobar la opción de cinco minutos y cerrar el asistente. Volver a abrirlo para verificar que conserva el nombre. Probar también en una cuenta que ya tenga la edición web y confirmar la identificación en MeshCentral. Tomar capturas reales con datos de prueba para la ficha. En las notas privadas de certificación, indicar cómo coordinar una sesión atendida con el operador. Revisar privacidad, disponibilidad, ficha y notas antes del envío.
