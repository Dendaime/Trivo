# Trivo

**Compañera diaria de desarrollo personal** que consolida en una sola vista sin fricción el equilibrio entre tus tres dimensiones: **Cuerpo**, **Mente** y **Espíritu**.

---

## Las 3 dimensiones

- **Cuerpo (Rojo / Magenta):** Métricas biométricas y actividad física consolidadas usando **Apple Health (HealthKit)** como hub central en iOS (Xiaomi Home / Zepp Life para balanza inteligente + Fitia para calorías → Apple Salud → Trivo).
- **Mente (Azul / Cyan):** 3 a 5 "victorias del día" concretas (*dopamina limpia*), check rápido diario, racha actual y resumen semanal de 7 días.
- **Espíritu / Alma (Verde):** Ocio intencional (anti-parálisis de elección) dividido en 3 estantes (**Libros**, **Series / Pelis**, **Videojuegos**) con estados **Backlog / En curso / Completado** y selector automático *"Elegir"*.

---

## Estructura del repositorio

```text
Trivo/
├── mobile/                 # App Flutter / Dart (iOS compilado en Xcode + Web preview)
│   ├── assets/images/      # Logo original, transparente, isotipo e ícono iOS 1024x1024
│   ├── ios/Runner/         # Info.plist + Runner.entitlements (HealthKit + Background Delivery)
│   └── lib/
│       ├── models/         # BodyDailyMetric, MindDailyGoal, MindGoalLog, SpiritItem, TrivoSettings
│       ├── services/       # LocalStorageService (offline-first), HealthKitService, VercelSyncService
│       ├── state/          # TrivoController (equilibrio diario, rachas, sync)
│       ├── theme/          # Tema Claro/Oscuro adaptable con acentos metálicos y cromados
│       ├── widgets/        # TrivoAsteriskGauge (indicador asterisco animado), ChromeCard
│       └── screens/        # Hoy, Cuerpo, Mente, Espíritu, Ajustes
└── backend/                # Backend Serverless listo para Vercel + Postgres/Neon
    ├── api/
    │   ├── health.ts       # GET /api/health
    │   └── sync.ts         # POST /api/sync (upsert bidireccional last-write-wins)
    ├── db/schema.sql       # Tablas body_daily_metrics, mind_daily_goals, mind_goal_logs, spirit_items
    ├── lib/                # Cliente Neon/Postgres + autenticación Bearer
    └── vercel.json
```

---

## 1. Compilar y ejecutar en iOS con Xcode

1. Instalá dependencias de Flutter y Pods en tu Mac:
   ```bash
   cd mobile
   flutter pub get
   cd ios && pod install && cd ..
   ```
2. Abrí el workspace en **Xcode** (no el `.xcodeproj`):
   ```bash
   open ios/Runner.xcworkspace
   ```
3. En Xcode → Target **Runner** → **Signing & Capabilities**:
   - Seleccioná tu **Team** de Apple Developer.
   - Verificá que **Bundle Identifier** sea `com.dendaime.trivo` (o el que prefieras en tu cuenta).
   - Verificá que la capacidad **HealthKit** (con **Background Delivery**) figure activa — ya está preconfigurada en `ios/Runner/Runner.entitlements` y `ios/Runner/Info.plist`.
4. Conectá tu iPhone físico (Apple Health solo entrega datos reales de balanza/Fitia en dispositivo físico) y presioná **Run (⌘R)**.

---

## 2. Desplegar el backend opcional en Vercel

La app funciona **100% offline-first** sin necesidad de configurar servidor. Cuando quieras activar respaldo histórico en la nube:

1. Creá un proyecto en **Vercel** conectado a este repositorio y configurá **Root Directory** en `backend`.
2. Agregá una base de datos **Neon / Vercel Postgres** desde **Storage** en Vercel (inyecta `DATABASE_URL` / `POSTGRES_URL` automáticamente).
3. Ejecutá `backend/db/schema.sql` en el SQL Editor de tu base Neon/Postgres.
4. Definí la variable de entorno `TRIVO_API_SECRET` en Vercel (una clave aleatoria segura).
5. En la app Trivo → botón **Ajustes** (esquina superior derecha) → pegá tu URL de Vercel (ej. `https://trivo-api.vercel.app`) y tu `TRIVO_API_SECRET`, probá con **Probar API** y tocá **Sincronizar**.

---

## 3. Desarrollo y pruebas locales

```bash
# Tests y análisis estático Flutter
cd mobile
flutter analyze
flutter test

# Typecheck del backend Vercel
cd ../backend
npm install
npm run typecheck
```
