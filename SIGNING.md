# Code signing policy

**Estado:** piloto sin firma de editor. El proyecto prepara su postulación a SignPath Foundation. Si la Fundación concede el servicio, se publicará aquí y en las páginas de descarga el crédito de firma correspondiente.

El mantenedor y autor del empaquetado es [Leandro Zappani](https://github.com/lzappani). Se propone al mantenedor como revisor del código y aprobador manual de versiones. La Fundación deberá confirmar si admite esa distribución de roles en un proyecto unipersonal. Los colaboradores responsables de la firma deben tener MFA en GitHub y SignPath.

La compilación se realiza en GitHub Actions sobre runners alojados por GitHub. Cada build verifica las dependencias por huella, compila, extrae el resultado y verifica sus metadatos. El flujo de firma propuesto acepta únicamente los dos instaladores externos de la versión aprobada. El ejecutable de MeshCentral pertenece al proveedor y se redistribuye byte a byte. La configuración propuesta tampoco firma por separado el desinstalador interno que genera NSIS. Toda firma de lanzamiento exige revisión del commit, aprobación humana en SignPath y verificación de Authenticode y del sello de tiempo en Windows antes de distribuir.

## Privacidad y permisos

La instalación por usuario guarda el nombre ingresado en el registro local y crea el acceso en Inicio. Al abrirlo, el asistente se conecta a asistencia.yvotyhub.com y comunica la organización, el equipo, la cuenta de Windows y datos técnicos del dispositivo. El operador recibe la solicitud de ayuda. El cliente decide sobre el acceso al escritorio y puede cerrar el asistente en cualquier momento. La opción de recordar la autorización dura cinco minutos para el mismo técnico con el proceso abierto. El instalador no configura arranque automático ni servicio de Windows. La desinstalación elimina los archivos de la aplicación, el acceso directo y el dato de organización que guardó el instalador.

Políticas de los servicios: [BiblioTech](https://bibliotech.com.ar/politica-de-privacidad/) · [Yvotyhub](https://yvotyhub.com/politica-de-privacidad/).

## Postulación y configuración

- [Formulario de SignPath Foundation](https://signpath.org/apply). Proyecto: **Soporte Windows**. Repositorio: https://github.com/lzappani/soporte-windows. Licencia: Apache-2.0. Mantenedor: Leandro Zappani. Descripción: dos instaladores por usuario para soporte remoto atendido de bibliotecas y empresas. El código propio es el empaquetado y la configuración de compilación.
- Adjuntar un enlace a la [última versión del piloto](https://github.com/lzappani/soporte-windows/releases) y a la [compilación](https://github.com/lzappani/soporte-windows/actions/workflows/build.yml). Informar que el proyecto es nuevo, está a cargo de una persona y presta soporte a los clientes de ambas marcas. La admisión y la reputación exigida las evalúa la Fundación.
- Después de la aprobación, vincular solo este repositorio a la GitHub App de SignPath. Crear el proyecto `soporte-windows`, importar [artifact.xml](signpath/artifact.xml) como `instaladores` y configurar la política `release-signing` con aprobación manual, verificación de origen, rama main y el workflow de este repositorio. Revisar el trabajo de terceros y la cobertura del desinstalador con la Fundación.
- En el entorno de GitHub `signpath`, definir la variable `SIGNPATH_ORGANIZATION_ID` y el secreto `SIGNPATH_API_TOKEN` de un usuario con permiso para solicitar firma. Ejecutar manualmente **Instaladores Windows** sobre main con **solicitar_firma**. Para nuevas versiones, actualizar la versión en build.py y las restricciones de ambos productos en artifact.xml antes de solicitar aprobación.

[Condiciones del programa](https://signpath.org/terms) · [Conector GitHub](https://docs.signpath.io/trusted-build-systems/github).
