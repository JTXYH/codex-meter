# AgentMeter

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · Español

<img src="Resources/AppIcon.png" alt="Icono de AgentMeter" width="96">

Aplicación nativa para la barra de menús de macOS que reúne en un solo panel las cuotas de **Codex** y **Antigravity**, el uso multidispositivo de Codex, los tokens en tiempo real y la actividad local de Antigravity. Haz clic en la barra de menús para abrir el panel.

AgentMeter evoluciona a partir de Codex Meter y es un proyecto independiente, sin afiliación con OpenAI ni con Google.

[Descargar última versión](https://github.com/JTXYH/codex-meter/releases/latest) · [Novedades de la versión 2.2.0](docs/releases/v2.2.0.md) · [Todas las versiones](https://github.com/JTXYH/codex-meter/releases) · [Informar de un problema](https://github.com/JTXYH/codex-meter/issues)

## Capturas

Las capturas usan datos de demostración.

| Panel de Codex | Panel de Antigravity |
| --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-codex-dark.png"><img src="docs/images/panel-codex.png" alt="Panel de Codex"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-antigravity-dark.png"><img src="docs/images/panel-antigravity.png" alt="Panel de Antigravity"></picture> |

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings.png" alt="Centro de ajustes unificado"></picture>

## Funciones

- **Panel multiagente y barra de menús** — Haz clic en **Codex** o **Antigravity** en la cabecera para cambiar de panel. Pasa el puntero por el nombre para consultar la cuota. El panel evita el Dock y admite el aspecto del sistema, claro u oscuro. La barra de menús muestra el progreso y el porcentaje restante de uno o ambos agentes, con prioridad para Gemini en Antigravity. Puedes ajustar el icono de 12 a 22 pt. El relleno rojo indica que queda menos del 30 % y el borde rojo señala un error de lectura.
- **Cuota y restablecimiento de Codex** — La tarjeta muestra el porcentaje restante de las 5 horas y, debajo, el de la semana. Si solo hay cuota semanal, esta ocupa el lugar principal. Puedes personalizar los mensajes de cuota disponible, baja o agotada. Si tienes créditos, la tarjeta muestra la reserva. Al alcanzar cualquiera de los límites, destaca el saldo disponible y la hora de restablecimiento de la cuota de la suscripción.
- **Detalle de hoy de Codex:** lectura incremental cada 5 segundos de los contadores locales de tokens (entrada, salida, caché y lista desplegable de *Modelos de hoy*). *Uso de hoy* registra el consumo desde la medianoche local del Mac por cuenta; haz clic en el porcentaje para ver cuánto consumiste antes y después de una tarjeta de reinicio.
- **Créditos, historial y actividad de Codex:** *Créditos y tarjetas de reinicio* agrupa el saldo de Credits (`1 Credit = US$0.04`) y las tarjetas de reinicio de solo lectura con sus fechas de caducidad. *Historial de la cuenta* muestra totales diarios, semanales, mensuales y anuales entre dispositivos, modelos, etiquetas Fast y porcentajes por peso de `credits`. *Actividad de la cuenta* reúne ayer, últimos 7 días, este mes, mapa de calor de 120 días, racha actual, tokens acumulados, pico diario y tarea individual más larga.
- **Cuota y consumo diario de Antigravity:** ejecuta `agy usage --json` para mostrar **Gemini** (tarjetas de 5 horas y semanal) y **Claude & GPT** (resumen compacto 3P) con sus horas de restablecimiento. *Cuota consumida hoy* registra el gasto local desde la medianoche con **suavizado por ciclo** para rebotes dinámicos y reinicios; haz clic en cada grupo para ver el detalle por ciclo.
- **Actividad local y conversaciones recientes de Antigravity:** lectura local en modo solo lectura de Antigravity de escritorio y Antigravity CLI para mostrar conversaciones totales, pasos acumulados, tamaño de caché, reparto escritorio/CLI, mapa de calor de pasos de 120 días y las 5 conversaciones más recientes.
- **Reloj en cabecera y ajustes unificados:** reloj opcional de hora del Pacífico (`PT`) con cambio automático al horario de verano y hora local, además del botón *Actualizar todo*. Permite configurar visibilidad y orden de tarjetas por agente (arrastre o flechas), tamaño de texto global o por módulo, intervalo de actualización (1–1440 min), modo de inicio, activación de Antigravity y ruta de `agy`, idioma y limpieza de datos locales.
- **Actualizaciones y privacidad:** actualizaciones integradas mediante Sparkle. El correo de Codex se oculta por defecto, se muestra durante 15 segundos al hacer clic y vuelve a ocultarse al cerrar el panel o cambiar de agente.

La interfaz admite chino simplificado, chino tradicional, inglés, japonés, coreano y español. En el primer inicio sigue el idioma preferido del sistema y usa inglés si no hay coincidencia.

## Instalación y uso

Requiere macOS 14 Sonoma o posterior. La compilación Universal es compatible con Apple Silicon e Intel.

- **Codex:** instala la [aplicación de escritorio o CLI de Codex](https://github.com/openai/codex) e inicia sesión con una cuenta de ChatGPT.
- **Antigravity** (opcional): instala e inicia sesión en la CLI de Antigravity (`agy`) para leer las cuotas; también puedes desactivar Antigravity o indicar la ruta de `agy` en Ajustes → General.

Pasos:

1. Descarga el ZIP desde [GitHub Releases](https://github.com/JTXYH/codex-meter/releases/latest), descomprímelo y mueve `CodexMeter.app` (mostrada como **AgentMeter**) a Aplicaciones.
2. Abre la aplicación y haz clic en el indicador de la barra de menús. Haz clic en un nombre de la cabecera para alternar entre Codex y Antigravity.
3. El botón superior derecho actualiza todos los agentes activos. Haz clic en `PT` para comparar la hora del Pacífico con la local. Abajo, el engranaje de la izquierda abre los ajustes y el botón de encendido de la derecha cierra la aplicación.
4. Elige inicio manual, al iniciar sesión o junto con Codex. Las dos últimas opciones son excluyentes. Seguir a Codex requiere la aplicación empaquetada y puede necesitar permiso para su ayudante en segundo plano en Ítems de inicio y extensiones de macOS.

El script de compilación usa firma ad-hoc por defecto, lo que no implica notarización de Apple. Si macOS bloquea el primer inicio, comprueba el origen y el archivo SHA-256 de la versión antes de usar Abrir igualmente en Ajustes del Sistema → Privacidad y seguridad.

Las versiones publicadas permiten buscar actualizaciones en Información y las comprueban automáticamente cada 6 horas. Sparkle verifica los paquetes antes de instalarlos. Las compilaciones de desarrollo no realizan comprobaciones automáticas.

## Origen y significado de los datos

| Datos | Origen y criterio |
| --- | --- |
| Cuenta, cuota y restablecimientos de Codex | `app-server` oficial del CLI local de Codex: `account/read` y `account/rateLimits/read`. |
| Tokens históricos, mapa de calor y resumen de Codex | Estadísticas de la cuenta de `account/usage/read`. Las fechas sin datos quedan vacías; no se completan con registros locales. |
| Modelos históricos y porcentajes de Codex | Endpoint oficial `daily-token-usage-breakdown`. Cada porcentaje es la suma de los pesos `credits` del modelo dividida por todos los pesos de la misma respuesta; no representa tokens ni coste en dólares. Si faltan pesos, solo se muestran los nombres de los modelos. |
| Tokens y modelos de hoy de Codex | Eventos de contadores del día en los registros locales de sesiones y archivos de Codex (solo este Mac). |
| Tarjetas de reinicio y saldo de Credits | Las tarjetas provienen de `rateLimitResetCredits` en `account/rateLimits/read` (solo lectura; no canjea tarjetas). Los Credits se convierten a una tasa fija de `1 Credit = US$0.04` y son independientes del coste de API por tokens. |
| Cuotas y restablecimientos de Antigravity | Ejecuta `agy usage --json` localmente para leer las ventanas de 5 horas y semanal de Gemini y Claude & GPT. Busca `agy` en la ruta configurada, `PATH`, `~/.local/bin/agy`, `/opt/homebrew/bin/agy` y `/usr/local/bin/agy`. |
| Cuota consumida hoy de Antigravity | Lecturas locales de `agy` registradas desde la medianoche local del Mac, sumadas por ciclo con suavizado de rebotes dinámicos. |
| Actividad local y conversaciones recientes de Antigravity | Lectura de solo lectura de `conversation_summaries.db` y del tamaño de `conversations/` en `~/.gemini/antigravity/` (escritorio) y `~/.gemini/antigravity-cli/` (CLI). |

Los recuentos de tokens de hoy y del historial de Codex comparten **límites de día en UTC** (semanas de lunes a domingo en UTC) para evitar solapamientos entre el «hoy» local y el «ayer» de la cuenta; los totales históricos nunca suman contadores locales en tiempo real. La *Cuota consumida hoy* de Codex y Antigravity y el mapa de calor de 120 días de Antigravity utilizan el **calendario y la medianoche locales** del Mac; las horas de restablecimiento y caducidad usan la zona horaria actual del Mac.

Si inicias sesión con una clave de API o Amazon Bedrock, es posible que falten datos de tu cuenta de ChatGPT. Cuando Codex devuelve una cuota válida, esta aparece en el panel y la barra de menús. El pie del panel indica si faltan datos de la cuenta o del historial. Si falla la consulta del historial, solo se conserva el anterior tras confirmar que la cuenta y el espacio de trabajo siguen siendo los mismos. Si falla la consulta de la cuota, se conserva la última lectura o se ofrece reintentar en la primera carga.

## Almacenamiento local y privacidad

Los ajustes, contadores locales, posiciones de lectura y lecturas locales de cuota se guardan en:

```text
~/Library/Application Support/CodexMeter/meter.sqlite
```

Al actualizar desde versiones anteriores de Codex Meter se conservan automáticamente esta ruta y tus preferencias. SQLite utiliza WAL y transacciones. Las instantáneas completas de la cuenta de Codex, el historial de tokens y los resultados de modelos solo permanecen en memoria. La aplicación no guarda ni sube el texto de las conversaciones, y abre las bases de datos cerradas de Antigravity en modo de solo lectura inmutable para no generar archivos WAL/SHM adicionales.

Las peticiones de historial de modelos de Codex utilizan la sesión existente de ChatGPT en `$CODEX_HOME/auth.json` (por defecto, `~/.codex/auth.json`). Tras comprobar la identidad de la cuenta, se envían a `chatgpt.com`. Los tokens de acceso no se escriben en la base de datos ni en los registros.

En Ajustes → Datos locales puedes eliminar las estadísticas locales guardadas (tokens locales de Codex y lecturas diarias de cuota de Codex y Antigravity) por antigüedad o borrarlas todas, conservando los registros originales de Codex y Antigravity, el historial de la cuenta y los ajustes. El límite de limpieza persiste para no volver a importar eventos antiguos al reiniciar.

No adjuntes tokens de acceso, `auth.json`, correos completos ni respuestas originales de la cuenta a incidencias públicas.

## Compilar desde el código fuente

Requiere Swift 6 (Xcode 16 o posterior).

```bash
git clone https://github.com/JTXYH/codex-meter.git
cd codex-meter
./scripts/build-app.sh release
```

El resultado se guarda en `dist/CodexMeter.app` (mostrada como **AgentMeter**). Cada compilación elimina primero los artefactos anteriores de `dist/`. El CLI de Codex seleccionado manualmente tiene prioridad; la búsqueda automática prefiere el incluido en la aplicación de escritorio Codex/ChatGPT y luego revisa las rutas habituales.

```bash
swift run CodexMeter
swift test
```

Consulta la [guía de publicación](docs/releasing.md) para empaquetar y firmar. La versión 1.x anterior se conserva en la [rama V1.0](https://github.com/JTXYH/codex-meter/tree/V1.0).

## Licencia

AgentMeter se distribuye bajo la [MIT + No Capture License (MITNC-1.1)](LICENSE). El código fuente es público. La sección 2 define quiénes quedan excluidos de la licencia. Las dependencias de terceros conservan sus respectivas licencias.
