# Mapa de evidencia SELinux — dew recovery
Fecha: 2026-12-24
Firmware: OS4.0.8.0.XBNMIXM / Android 17 / API 37
Policy vendor compilada: 202404
Rama del device tree: crypto/dew-pbrp-metadata-20261224
Base TeamWin inspeccionada: android-14.1

## Resultado ejecutivo

La OTA aporta evidencia suficiente para describir qué dominios, ejecutables, propiedades y nodos participan en Microtrust/Beanpod. No aporta una policy fuente portable para el recovery: `vendor_sepolicy.cil` es una policy vendor ya compilada y versionada. No se debe copiarla entera ni convertir sus reglas a ciegas.

La integración SELinux queda **bloqueada antes de editar reglas .te o habilitar servicios**. Falta fijar el manifest/base de compilación exacta de recovery y obtener su policy fuente efectiva (tipos, atributos, macros, neverallow y dominios disponibles). La policy del recovery no es automáticamente la policy del Android arrancado.

## Evidencia stock concreta

Origen: `dew_OS4.0.8.0_XBNMIXM_OTA_payload_extract/vendor_fs/etc/selinux/`.

### 1. Versión y property context

- `plat_sepolicy_vers.txt` contiene `202404`.
- `vendor_property_contexts:973` asigna `vendor.soter.teei.` a `u:object_r:vendor_mtk_soter_teei_prop:s0`.
- El CIL declara `vendor_mtk_soter_teei_prop` (líneas 4541–4542).
- La policy compilada concede `property_service set` y lectura del backing property file a varios dominios concretos, incluidos `tee_202404` y `hal_keymint_default`. No es una autorización genérica para `init` o `recovery`.

### 2. File contexts de ejecutables

El `vendor_file_contexts` de la OTA asigna:

| Objeto | Tipo SELinux stock |
|---|---|
| `/vendor/bin/teei_daemon` | `tee_exec` |
| KeyMint Beanpod `android.hardware.security.keymint@3.0-service.beanpod` | `hal_keymint_default_exec` |
| Gatekeeper Beanpod `android.hardware.gatekeeper-service.beanpod` | `hal_gatekeeper_default_exec` |

El CIL declara los dominios `tee_202404`, `hal_keymint_default` y `hal_gatekeeper_default`, además de los tipos `*_exec`. La policy stock contiene reglas de transición asociadas al init vendor versionado. Esas transiciones no demuestran que el init de recovery, ejecutándose bajo su dominio propio, pueda reproducirlas.

### 3. Device-node contexts y accesos

Etiquetas stock relevantes observadas en `vendor_file_contexts`:

| Nodo | Tipo |
|---|---|
| `/dev/rpmb0`, `/dev/emmcrpmb0` | `teei_rpmb_device` |
| `/dev/tz_vfs` | `teei_vfs_device` |
| `/dev/teei_fp` | `teei_fp_device` |
| `/dev/isee_tee0`, `/dev/teei_client` | `teei_client_device` |
| `/dev/teei_config` | `teei_config_device` |
| `/dev/teei_loader` | `tee_device` |
| `/dev/ut_keymaster` | `ut_keymaster_device` |

La policy vendor compilada contiene accesos diferenciados: `tee_202404` accede a los dispositivos TEE/VFS/config/RPMB/Keymaster; KeyMint y Gatekeeper tienen acceso a `teei_client_device`; KeyMint también puede publicar la propiedad Soter. El daemon TEE tiene reglas adicionales para RPMB. No se deben reducir estas reglas a `allow recovery device:chr_file *` ni abrir RPMB globalmente.

### 4. Binder, AIDL y HIDL

- El firmware utiliza KeyMint AIDL v3 y Gatekeeper AIDL Beanpod.
- La policy de servicio de plataforma y la policy de hwservice vendor son planos distintos. Los servicios AIDL estándar KeyMint/Gatekeeper deben resolverse contra los service contexts y tipos de plataforma que realmente estén presentes en la base de recovery.
- La OTA contiene interfaces HIDL Microtrust en `vendor_hwservice_contexts` con tipos como `teei_hal_thh_hwservice`, `teei_hal_ifaa_hwservice` y `teei_hal_wechat_hwservice`. No todas las interfaces del vendor son necesariamente requeridas por el camino de desbloqueo.
- TeamWin `android-14.1/Android.mk` empaqueta `plat_service_contexts`, `plat_hwservice_contexts`, `vendor_hwservice_contexts`, `servicemanager` y `hwservicemanager`; con `TW_INCLUDE_CRYPTO` también incluye Keystore2 y `plat_keystore2_key_contexts`. Eso no incorpora automáticamente los tipos ni las reglas vendor de dew a la policy compilada del recovery.
- La inspección de TeamWin no demuestra que `vendor_service_contexts`, todos los HIDL de Microtrust o sus reglas CIL estén integrados en el ramdisk de dew.

## Implicaciones para la integración

1. **No copiar `vendor_sepolicy.cil`**: es policy compilada, usa dominios versionados (por ejemplo `init_202404`, `tee_202404`) y depende de tipos/atributos de la plataforma vendor. Mezclarla con otra base puede producir conflictos, reglas huérfanas o errores de policy version.
2. **No reutilizar directamente los nombres stock sin comprobarlos**: `hal_keymint_default`, `hal_gatekeeper_default`, `tee_202404` y sus tipos pueden no existir en la policy de recovery o tener atributos incompatibles.
3. **No asumir que el dominio init es el mismo**: las transiciones stock parten de init vendor versionado; recovery puede iniciar bajo `recovery`. Hace falta una transición explícita y válida para el dominio real de recovery, o un diseño de servicio que la base admita.
4. **No usar permissive ni reglas comodín**: las denegaciones deben resolverse por AVC concreto y por servicio/nodo mínimo. RPMB es especialmente sensible; no se requiere aprovisionar ni escribir RPMB para esta auditoría.
5. **No habilitar todavía `init.recovery.crypto.rc`**. Sigue fuera del import del init principal.

## Siguiente trabajo, en orden seguro

- Fijar el manifest, commit y rama exactos de TeamWin/recovery y el conjunto de repositorios de policy que compilan esa imagen.
- Extraer de esa misma base las definiciones efectivas de `recovery`, init, atributos HAL, tipos de servicio, macros de transición y reglas neverallow.
- Determinar qué interfaces HIDL de Microtrust necesita realmente `teei_daemon` en el firmware dew; no habilitar THH/IFAA/Soter adicionales por mera presencia en la OTA.
- Preparar un diseño mínimo de policy y contextos como propuesta, sin activar servicios: property, executable, device-node y AIDL/HIDL service labels.
- Compilar policy con la toolchain exacta, ejecutar los chequeos neverallow y validar los contextos empaquetados.
- Solo después, integrar init RC y probar arranque/logs AVC/Binder/VINTF en recovery. Mantener SELinux enforcing.

## Integridad y límites

- Esta auditoría fue de lectura de archivos de OTA y de código fuente público TeamWin.
- No se copiaron políticas compiladas ni se añadieron permisos SELinux.
- No se modificaron blobs propietarios ni se publicaron.
- No se leyeron/exportaron claves, no se ejecutó aprovisionamiento, no se accedió a RPMB y no se modificó /data.
- No se compiló una imagen, no se arrancó una nueva recovery y no se escribió ninguna partición del teléfono.

**Conclusión:** el bloqueo quedó mucho mejor delimitado, pero no sería responsable inventar una policy recovery sin fijar primero la base SELinux que realmente se va a compilar.
