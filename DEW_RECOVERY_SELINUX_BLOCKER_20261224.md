# Bloqueo de integración: SELinux de Microtrust/KeyMint en recovery

Fecha: 2026-12-24  
Ámbito: recovery dew, OS4.0.8.0.XBNMIXM

## Hallazgo

La cadena de servicios experimental no debe activarse solamente porque los ejecutables y sus dependencias ELF estén presentes. La auditoría de la OTA encontró etiquetas SELinux y contextos de propiedades que todavía no se han integrado en la política del recovery.

Evidencia de los archivos stock:

- `vendor_property_contexts` asigna el prefijo `vendor.soter.teei.` al tipo `vendor_mtk_soter_teei_prop`. El servicio TEE usa `vendor.soter.teei.init=INIT_OK` para indicar que el transporte está listo.
- `vendor_file_contexts` asigna tipos concretos a `teei_daemon`, KeyMint Beanpod, Gatekeeper Beanpod y nodos como `/dev/teei_client`, `/dev/teei_config`, `/dev/tz_vfs`, `/dev/ut_keymaster`, `/dev/rpmb0` y `/dev/mmcblk0rpmb`.
- `vendor_service_contexts` y `vendor_hwservice_contexts` incluyen interfaces HIDL de Microtrust.
- La OTA también contiene una política vendor CIL compilada. No se ha copiado ni mezclado automáticamente con la política de recovery.

## Por qué el RC queda desactivado

La ruta experimental `init.recovery.crypto.rc` define el orden Microtrust -> KeyMint/Gatekeeper y evita el ciclo anterior con Keystore2. Sin embargo, el recovery actual aún no tiene demostrada la integración de:

1. El contexto de propiedad para `vendor.soter.teei.init` y un tipo compatible con la política del recovery.
2. Los tipos y reglas de acceso de los nodos TEE/RPMB.
3. Los contextos de ejecutables necesarios para las transiciones SELinux.
4. Los servicios Binder/AIDL de KeyMint y Gatekeeper y sus permisos de registro.
5. La política de servicio para las interfaces Microtrust utilizadas por el daemon.

La inspección de `Android.mk` de TeamWin android-14.1 confirma que se empaquetan ciertos contextos de plataforma y hwservice, pero no prueba que se añadan automáticamente todos los contextos vendor específicos de dew al ramdisk de recovery.

**Decisión:** `init.recovery.crypto.rc` permanece en el árbol como experimento, pero `init.recovery.mt6768.rc` no lo importa. Es una barrera deliberada hasta compilar y verificar la política correcta.

## Trabajo pendiente

- Construir una política recovery mínima y específica para los dominios, propiedades, nodos y servicios necesarios.
- Comprobar tipos/atributos contra la policy base real de la rama TWRP y el nivel de envío del vendor.
- Integrar los contextos de propiedad, archivo, servicio y hwservice en las rutas que realmente consume init/servicemanager durante el arranque recovery.
- Ejecutar comprobaciones de política (incluidas reglas neverallow) y validar los contextos del ramdisk final.
- Verificar los logs AVC y el registro Binder/VINTF durante un arranque real.

No se debe importar a ciegas todo `vendor_sepolicy.cil`, ni ejecutar el recovery con SELinux permissive para ocultar errores. Tampoco se deben añadir permisos amplios a /dev o RPMB.

## Seguridad y pruebas

Los cambios pendientes son de política y runtime, no requieren leer el contenido de claves. No se ha invocado `init_thh`, aprovisionamiento de keybox, ni ninguna rutina de escritura RPMB. No se han modificado particiones persistentes del dispositivo.
