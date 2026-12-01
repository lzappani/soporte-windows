# Soporte Windows

Instaladores de asistencia remota atendida para BiblioTech e Yvotyhub. Durante la instalación, el cliente ve el logo de su marca e ingresa el **Nombre de la empresa o institución**. El instalador crea un acceso en Inicio para su usuario de Windows. El cliente abre ese acceso cuando necesita soporte, ve la solicitud del técnico y decide si permite controlar su escritorio. Puede recordar al mismo técnico durante cinco minutos mientras el asistente sigue abierto. Para terminar el soporte, elige **Salir** en el asistente. Puede desinstalarlo desde Aplicaciones de Windows.

**Descargas y soporte:** [BiblioTech](https://bibliotech.com.ar/soporte/windows/) · [Yvotyhub](https://yvotyhub.com/soporte/windows/) · [Versiones del proyecto](https://github.com/lzappani/soporte-windows/releases).

## Compilación

En Ubuntu 24.04, con Python del sistema:

```sh
sudo apt-get install nsis mono-devel p7zip-full python3-pil python3-pefile ca-certificates
/usr/bin/python3 build.py
```

Los archivos quedan en `dist/`. El código de este repositorio genera los dos envoltorios NSIS. El ejecutable interior es el [MeshCentral Assistant oficial](https://github.com/Ylianst/MeshCentralAssistant), con un perfil de grupo por marca. El binario base de [MeshCentral 1.3.2](https://github.com/Ylianst/MeshCentral/blob/01f2d97fd818bbc7c7bb61a0d93c580e8eb10ba4/agents/MeshCentralAssistant.exe) tiene SHA-256 `b4a974f75435a50b2ebdcdc862eeb5ac310a4b68b44a8b3bce8e46b9e60dcb99`.

La compilación lee de [profiles](profiles/) el perfil que se distribuye con cada marca y conserva el servidor, la huella del certificado, el grupo y el modo de conexión. Agrega el título y el logo en el archivo oficial de configuración `Asistente.msh` junto al ejecutable original de MeshCentral 1.3.2. Comprueba el ejecutable por SHA-256 y compara el perfil extraído del resultado. Las fuentes y las huellas están en [build.py](build.py). El logo del sitio se convierte en cabecera e icono a partir de los PNG de [assets](assets/).

## Code signing policy

Los instaladores ofrecidos en ambas webs llevan la autofirma de Leandro Zappani y un sello de tiempo de DigiCert. Windows puede mostrar un aviso de editor desconocido. El mantenedor presentó la solicitud de firma gratuita a SignPath Foundation. La [política de firma y privacidad](SIGNING.md) describe los artefactos, responsables y tratamiento de datos. Se puede verificar cada versión con su archivo SHA256SUMS.

## Licencia

Código de empaquetado bajo [Apache License 2.0](LICENSE). Los logos y nombres identifican a las dos marcas de Leandro Zappani. La licencia conserva los derechos de marca según su sección 6. MeshCentral Assistant es un proyecto de terceros bajo Apache License 2.0. [Avisos y procedencia](NOTICE).

## Microsoft Store

La edición piloto de **Soporte BiblioTech** guarda el nombre de la institución en el primer inicio. Las instrucciones para reservar el nombre, compilar el paquete y probarlo con una biblioteca están en la [guía de Microsoft Store](store/README.md).

### Dos marcas en el mismo usuario de Windows

Desde 0.2.1 cada instalación genera en la PC su propio certificado de dispositivo de 3072 bits. MeshCentral Assistant carga su perfil y su identidad portátil desde el directorio de esa marca. La reinstalación conserva el certificado y el nombre. El acceso de Inicio comprueba la identidad antes de abrir el asistente oficial. Para cambiar de marca, elegir **Salir** y abrir el otro acceso. El primer uso de esta edición en una PC del piloto anterior puede crear una ficha nueva. Los eventos históricos siguen asociados a la ficha original. El operador ve el nombre de la institución cuando recibe la solicitud de ayuda. Para mostrar el alias en Mis dispositivos, desmarcar **Nombre del Sistema Operativo**.
