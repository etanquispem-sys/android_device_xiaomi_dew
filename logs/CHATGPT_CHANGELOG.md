# ChatGPT change log — 2026-12-24

## Entry: Microtrust / KeyMint startup ordering
- **Author:** ChatGPT (assisted change; user authorized project work).
- **File:** `recovery/root/init.recovery.crypto.rc`.
- **Before:** `teei_daemon` waited for `init.svc.keystore2=running`; KeyMint waited for the TEE-ready property. This formed a circular dependency.
- **After:** the `on fs` trigger sets permissions on verified TEE/RPMB nodes and starts `teei_daemon`; `vendor.soter.teei.init=INIT_OK` starts KeyMint and Gatekeeper. Service classes/users now match the stock OS4.0.8.0 init declarations.
- **Why:** reproduce the stock Microtrust startup order and remove the keystore2-before-KeyMint cycle.
- **Safety:** original file backed up at `C:\Users\Sala de Estar\Desktop\TWRP_dew_Audit\source_backups\20261224_crypto_rc_prepatch\init.recovery.crypto.rc`. Original SHA-256 `CDA872709466549ED4A855046FAC854C4E5586BDEE823CAA29593D3A13FE17DF`; updated SHA-256 `4EEC806436F87852E4EDEF7B92F4C5FAB82FEF72E991570E46CBB22459265BBF`.
- **Verification:** static checks passed for service declarations, trigger order, absence of active keystore2 prerequisite, absence of persistent-data/RPMB directory mutations, and continued non-import by the main recovery init.
- **Not claimed:** no init-parser test, native build, recovery boot test, KeyMint operation in recovery, metadata mapping, FBE unlock, /data mount, image generation or flash.
