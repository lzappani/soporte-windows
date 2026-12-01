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

**Soporte y privacidad:** [Soporte BiblioTech](https://bibliotech.com.ar/soporte/) · [Privacidad del asistente para la ficha](https://github.com/lzappani/soporte-windows/blob/main/store/PRIVACIDAD.md) · [Datos que transmite el asistente](../SIGNING.md#privacidad-y-permisos).

## Antes de publicar

Probar con distribución privada en una PC Windows x64. Instalar desde la tienda, abrir desde Inicio, escribir «Biblioteca de Prueba» y comprobar en la consola que el técnico ve la biblioteca junto al nombre del equipo. Rechazar una solicitud, aceptar la siguiente, comprobar la opción de cinco minutos y cerrar el asistente. Volver a abrirlo para verificar que conserva el nombre. Probar también en una cuenta que ya tenga la edición web y confirmar la identificación en MeshCentral. Revisar la captura incluida y, si se desea, tomar una segunda captura de la solicitud de autorización con datos de prueba. En las notas privadas de certificación, indicar cómo coordinar una sesión atendida con el operador. Revisar privacidad, disponibilidad, ficha y notas antes del envío.

## Archivos para el Centro de partners

Después de la verificación de la cuenta de Empresa, reservar el nombre y copiar los tres datos públicos de identidad indicados arriba. Configurar esas variables en GitHub y generar el paquete con identidad definitiva. En **Aplicaciones y juegos → Soporte BiblioTech → Nuevo envío** completar:

| Sección | Qué preparar |
|---|---|
| Paquetes | El archivo `Soporte-BiblioTech-x64.msix` generado con la identidad reservada. |
| Ficha en español | La descripción de esta guía, el enlace de privacidad del asistente y los PNG del artefacto **ficha-store-bibliotech**. |
| Captura de escritorio | `Primer-inicio.png`. Texto alternativo sugerido: «El asistente pide el nombre de la institución antes de solicitar soporte». |
| Icono | `Icono.png`, con el logo de BiblioTech en formato cuadrado de 300 px. |
| Disponibilidad | Producto gratuito. Para el piloto, elegir una audiencia privada con la cuenta de prueba antes de la distribución general. |
| Propiedades y clasificación por edad | Revisar el permiso de escritorio indicado arriba y completar el cuestionario con las funciones reales del asistente. |

**Notas para certificación.** “Instalen la aplicación en una PC Windows x64. Al abrirla, ingresen ‘Biblioteca de Prueba’ y pulsen ‘Abrir asistente’. Pueden coordinar una sesión atendida con el operador en leandro@zappani.com.ar. El cliente no necesita iniciar sesión. Cuando el técnico solicite el escritorio, prueben primero Rechazar y luego Aceptar en una segunda solicitud. Para finalizar, elijan Salir en el icono del asistente”.

Antes del envío, probar el candidato con la identidad definitiva en una PC limpia y ejecutar el Windows App Certification Kit. Después de certificar, repetir desde el enlace de la Store que se compartirá por chat. La primera instalación debe completarse con la protección de Windows activada y el usuario debe poder rechazar el acceso al escritorio. [Criterios de preparación de Microsoft](https://learn.microsoft.com/en-us/windows/apps/publish/store-readiness-checklist).
