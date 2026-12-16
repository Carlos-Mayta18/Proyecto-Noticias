# Al Grano Perú — Noticias sin clickbait en lectura rápida

> **Documento rector del repositorio.** *(El nombre comercial del proyecto es referencial y puede ajustarse antes de la publicación en Google Play).*

[![Architecture](https://img.shields.io/badge/Arquitectura-Serverless%20%7C%20Zero--Cost-10B981)](#arquitectura-del-sistema)
[![Backend](https://img.shields.io/badge/Backend-Python%20%2B%20Gemini-3776AB)](#stack-tecnológico)
[![Database](https://img.shields.io/badge/Database-Firebase%20Firestore-FFCA28)](#stack-tecnológico)
[![Mobile](https://img.shields.io/badge/Mobile-Flutter%20%2B%20AdMob-02569B)](#stack-tecnológico)

---

## 1. Propuesta de Valor

**Al Grano Perú** es una aplicación móvil informativa dirigida al público general en el Perú, diseñada para combatir el *clickbait*, el relleno editorial y la publicidad invasiva de los portales de noticias tradicionales.

Cada noticia se transforma automáticamente en una **tarjeta de lectura rápida** compuesta por:

- **Titular directo y neutral:** sin sensacionalismo ni preguntas gancho.
- **3 puntos clave:** los hechos esenciales resumidos para leer en menos de 20 segundos.
- **Atribución y enlace a la fuente original:** acceso directo al artículo del medio peruano correspondiente, garantizando transparencia y cumplimiento de políticas de derechos de autor de Google Play.

### Verticales de contenido (Perú)

| Categoría | Cobertura principal |
| :--- | :--- |
| **Economía de bolsillo** | Retiros AFP, CTS, bonos estatales, tipo de cambio (USD/PEN), inflación y finanzas personales. |
| **Alertas urbanas** | Cortes programados de agua (Sedapal) y luz (Luz del Sur / Pluz), tránsito, desvíos y clima. |
| **Deportes** | Liga 1, Selección Peruana, torneos internacionales y futbolistas peruanos en el exterior. |
| **Actualidad nacional** | Política, sociedad, medidas del Ejecutivo/Congreso y sucesos relevantes a nivel nacional. |

### Fuentes RSS iniciales (Perú)

- **Economía de bolsillo:** Diario Gestión, El Comercio (Economía), La República (Economía).
- **Alertas urbanas:** RPP Noticias, Google News RSS (consultas específicas de servicios en Perú como Sedapal y cortes de luz).
- **Deportes:** Depor, El Comercio (Deporte Total).
- **Actualidad nacional:** El Comercio (Portada), La República (Portada), Perú21.

### Modelo operativo y monetización

- **Infraestructura de costo cercano a cero:** no se alquilan servidores tradicionales (VPS/EC2). Toda la ingesta corre en runners efímeros de GitHub Actions y la distribución de datos se apoya en la capa gratuita/escalable de Firebase Firestore.
- **Monetización sostenible:** integración no invasiva de **Google AdMob** (Banners y Native Ads intercalados cada cierta cantidad de tarjetas en el feed), respetando la experiencia de lectura.

---

## 2. Arquitectura del Sistema

El sistema está diseñado en **4 etapas desacopladas** agrupadas en dos grandes bloques: el **Pipeline de Ingesta Automatizada** (escritura) y la **Aplicación Móvil** (lectura). Firestore actúa como frontera desacoplada para que el tráfico de miles de usuarios nunca impacte ni sature el proceso de automatización.

```mermaid
flowchart TD
    subgraph B1["Bloque 1: Pipeline de Ingesta y Procesamiento (Escritura)"]
        GHA["1. GitHub Actions - Cron horario y workflow_dispatch (Ubuntu Runner efímero)"]
        RSS["2a. Ingesta RSS (Python) - Lectura de feeds públicos de medios peruanos"]
        DEDUP["2b. Deduplicación - Hash SHA-256 de la URL vs. Firestore"]
        SKIP["Descartar noticia existente"]
        AI["2c. Procesamiento IA - Google Gemini Flash (Titular neutral, 3 puntos y categoría en JSON)"]
    end

    subgraph B2["Capa Intermedia Desacoplada"]
        FS[("3. Firebase Firestore - Colección news/{url_hash} (Lectura pública / Escritura Admin SDK)")]
    end

    subgraph B3["Bloque 2: Aplicación Móvil y Monetización (Lectura)"]
        APP["4. App Móvil (Flutter) - Feed paginado / tiempo real y filtros"]
        ADMOB["Google AdMob - Banners y Native Ads intercalados"]
        SRC["Medio Original (Web) - Botón de atribución / Enlace externo"]
    end

    GHA --> RSS
    RSS --> DEDUP
    DEDUP -- "Ya existe" --> SKIP
    DEDUP -- "Noticia nueva" --> AI
    AI --> FS
    FS --> APP
    APP <--> ADMOB
    APP --> SRC
```

### Detalle de las 4 etapas

1. **Orquestación y Automatización (GitHub Actions):**
   - Ejecuta el pipeline automáticamente cada hora mediante `schedule` (`cron`) sobre un runner efímero `ubuntu-latest`.
   - Expone `workflow_dispatch` para ejecuciones manuales bajo demanda durante desarrollo, pruebas o eventos de última hora.
2. **Backend de Ingesta y Procesamiento (Python + IA):**
   - Consulta canales RSS públicos de medios peruanos configurados.
   - Calcula un **hash determinístico (SHA-256)** de la URL normalizada de cada artículo y verifica su existencia en Firestore antes de invocar a la IA (ahorrando tokens y evitando duplicados).
   - Envía únicamente noticias nuevas a la **API de Google Gemini** (mediante el SDK oficial `google-genai` con `gemini-3.5-flash-lite` desde Google AI Studio) usando *Structured Outputs* para garantizar **JSON estructurado**: titular directo, exactamente 3 puntos clave y clasificación en una de las categorías válidas.
3. **Base de Datos Central (Firebase Firestore):**
   - Almacena las tarjetas ya curadas usando el `url_hash` como ID del documento.
   - Protegida mediante **Firestore Security Rules**: solo el script backend (autenticado con Firebase Admin SDK) tiene permisos de escritura; la app móvil únicamente tiene permisos de lectura.
4. **Aplicación Móvil (Flutter + AdMob):**
   - Consume las tarjetas ordenadas cronológicamente con paginación y filtrado por categoría.
   - Renderiza cada tarjeta con diseño limpio, atribución visible del medio y enlace directo a la noticia original.
   - Intercala anuncios de Google AdMob de forma controlada para monetizar sin degradar la experiencia de usuario.

### Modelo de datos sugerido en Firestore

Colección principal: `news` (ID de documento: `<sha256_de_url_normalizada>`)

```json
{
  "url_hash": "a3f5c8e9...",
  "original_url": "https://ejemplo.pe/economia/noticia-original",
  "source_name": "Nombre del Medio",
  "category": "economia",
  "headline": "Titular directo, neutral y sin clickbait",
  "bullet_points": [
    "Primer dato clave concreto y verificable.",
    "Segundo dato clave con cifras, fechas o alcance.",
    "Tercer dato clave con impacto práctico para el ciudadano."
  ],
  "published_at": "2026-12-15T14:30:00Z",
  "created_at": "2026-12-15T15:00:05Z",
  "is_active": true
}
```

---

## 3. Stack Tecnológico

| Capa | Tecnología principal | Propósito y librerías clave |
| :--- | :--- | :--- |
| **Orquestación / CI-CD** | GitHub Actions | Ejecución programada horaria (`cron`), ejecuciones manuales (`workflow_dispatch`) y gestión segura de secretos. |
| **Backend de Ingesta** | Python 3.11+ | Lectura de RSS (`feedparser`), normalización/hashing (`hashlib`), peticiones HTTP (`httpx` / `requests`), validación de esquema (`pydantic`) y escritura en DB (`firebase-admin`). |
| **Procesamiento IA** | Google Gemini API (`google-genai`) | Modelo `gemini-3.5-flash-lite` (vía Google AI Studio) con *Structured Outputs* (Pydantic) para resúmenes neutrales en JSON limpio y bajo costo. |
| **Base de Datos** | Firebase Firestore | Base de datos NoSQL serverless, consultas paginadas e indexadas por categoría/fecha, con reglas de seguridad estrictas de solo lectura para clientes. |
| **Aplicación Móvil** | Flutter (Dart) | Interfaz multiplataforma (prioridad Android / Google Play), consumo de Firestore (`cloud_firestore`), gestión de estado (Riverpod o Provider) y apertura de fuentes externas (`url_launcher`). |
| **Monetización** | Google AdMob | SDK oficial `google_mobile_ads` para Banners y Native Ads intercalados en el feed. |
| **Distribución** | Google Play Console | Firma de artefactos (`.aab`), pruebas cerradas, cumplimiento de políticas de contenido/atribución y publicación. |

---

## 4. Estructura de Carpetas Sugerida

El repositorio sigue un enfoque **monorepo limpio**, separando la automatización y el bot de ingesta en Python de la aplicación móvil en Flutter y la configuración de Firebase.

```text
proyecto-noticias/
├── .github/
│   └── workflows/
│       └── ingest_news.yml          # Workflow horario (cron) + disparador manual
│
├── backend/                         # Bot de ingesta, deduplicación y resumen con IA
│   ├── src/
│   │   ├── config.py                # Carga de variables de entorno y categorías válidas
│   │   ├── feeds.py                 # Catálogo de canales RSS peruanos y parser
│   │   ├── dedup.py                 # Normalización de URLs y generación de hash SHA-256
│   │   ├── ai_processor.py          # Cliente Google Gemini (google-genai), prompt y validación JSON
│   │   ├── firestore_client.py      # Conexión Firebase Admin SDK (consulta y escritura)
│   │   └── main.py                  # Punto de entrada del pipeline
│   ├── prompts/
│   │   └── summarize_news.txt       # System prompt versionado para resúmenes neutrales
│   ├── tests/                       # Pruebas unitarias (dedup, parser RSS, esquema JSON)
│   ├── .env.example                 # Plantilla de variables para ejecución local
│   └── requirements.txt             # Dependencias de Python
│
├── mobile/                          # Aplicación móvil en Flutter
│   ├── android/                     # Configuración Android, Manifest (AdMob App ID), firma
│   ├── ios/                         # Configuración iOS (preparado para futura expansión)
│   ├── lib/
│   │   ├── core/                    # Tema, constantes, utilidades, configuración AdMob
│   │   ├── data/                    # Modelos de tarjeta y repositorio de Firestore
│   │   ├── features/
│   │   │   ├── feed/                # Pantalla principal, tarjetas, paginación y ads intercalados
│   │   │   ├── categories/          # Filtros por vertical (Economía, Alertas, Deportes, Actualidad)
│   │   │   └── settings/            # Acerca de, política de privacidad y atribución de fuentes
│   │   └── main.dart                # Inicialización de Firebase, AdMob y app Flutter
│   ├── test/                        # Pruebas de widgets y lógica de estado
│   └── pubspec.yaml                 # Dependencias Flutter
│
├── firebase/                        # Infraestructura como código para Firebase
│   ├── firestore.rules              # Reglas de seguridad (solo lectura pública en /news)
│   └── firestore.indexes.json       # Índices compuestos (ej. category + published_at DESC)
│
├── .gitignore                       # Exclusión de .env, claves JSON, build artifacts, keystores
└── README.md                        # Este documento rector
```

---

## 5. Credenciales y Variables de Entorno

> **Regla de seguridad:** Nunca subir archivos `.env`, llaves privadas de Firebase (`serviceAccountKey.json`), claves de API ni archivos de firma de Android (`*.jks`, `key.properties`) al repositorio.

### A. GitHub Secrets y Backend Python (`backend/.env` en local)

| Variable / Secret | Requerida | Descripción |
| :--- | :---: | :--- |
| `GEMINI_API_KEY` | Sí | Clave de API generada en Google AI Studio (`aistudio.google.com`). |
| `GEMINI_MODEL` | No | Modelo de Gemini a utilizar (por defecto `gemini-3.5-flash-lite`; permite cambiar a `gemini-3.5-flash-lite-lite` u otro sin tocar código). |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | Sí | Contenido JSON (o codificado en Base64) de la cuenta de servicio de Firebase Admin SDK con permisos de escritura en Firestore. |
| `MAX_ARTICLES_PER_RUN` | No | Límite máximo de noticias nuevas a procesar por ejecución para controlar presupuesto de tokens (p. ej., `15`). |
| `LOG_LEVEL` | No | Nivel de trazabilidad del script (`INFO`, `DEBUG`, `WARNING`). |

### B. Firebase y Aplicación Móvil (`mobile/`)

| Recurso / Variable | Ubicación | Descripción |
| :--- | :--- | :--- |
| `google-services.json` | `mobile/android/app/` | Configuración del proyecto Firebase para Android (generado desde Firebase Console o `flutterfire configure`). |
| `firebase_options.dart` | `mobile/lib/` | Opciones tipadas de conexión generadas por FlutterFire CLI. |

### C. Google AdMob (`mobile/`)

| Identificador | Ubicación | Descripción |
| :--- | :--- | :--- |
| `ADMOB_ANDROID_APP_ID` | `AndroidManifest.xml` | ID de la aplicación en AdMob (`ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`). Usar IDs oficiales de prueba durante desarrollo. |
| `ADMOB_BANNER_UNIT_ID` | Config / `--dart-define` | ID del bloque de anuncios tipo Banner. |
| `ADMOB_NATIVE_UNIT_ID` | Config / `--dart-define` | ID del bloque de anuncios tipo Native Ad para intercalar en el feed. |

### D. Firma y Publicación Android (Solo Release)

| Recurso / Variable | Descripción |
| :--- | :--- |
| `upload-keystore.jks` | Archivo de llave de firma de la aplicación (almacenado fuera de Git). |
| `key.properties` | Credenciales locales del keystore (`storePassword`, `keyPassword`, `keyAlias`, `storeFile`). |

---

## 6. Hoja de Ruta (Roadmap)

### Fase 0: Aprovisionamiento y Configuración Base
- [ ] Inicializar estructura de carpetas del monorepo y configurar `.gitignore`.
- [ ] Crear proyecto en **Firebase** y habilitar **Cloud Firestore** en modo producción.
- [ ] Generar cuenta de servicio (Admin SDK) para el backend y registrar app Android para Flutter.
- [ ] Obtener clave de API en **Google AI Studio** (`GEMINI_API_KEY`) para usar `gemini-3.5-flash-lite`.
- [ ] Crear cuenta y aplicación en **Google AdMob** (trabajar inicialmente con IDs de prueba).
- [ ] Configurar **GitHub Secrets** en el repositorio.

### Fase 1: Backend de Ingesta y Curación con IA (Python)
- [ ] Seleccionar y validar la lista inicial de canales RSS públicos de medios peruanos confiables por vertical.
- [ ] Implementar lector RSS, limpieza de HTML y normalización de fechas/URLs.
- [ ] Implementar generación de hash SHA-256 y verificación previa de existencia en Firestore (deduplicación).
- [ ] Diseñar y afinar el *system prompt* para asegurar neutralidad, cero *clickbait*, 3 puntos clave y salida JSON estricta.
- [ ] Implementar validación de esquema de la respuesta de IA y escritura segura en Firestore.
- [ ] Añadir pruebas unitarias básicas (hashing, parseo de RSS y validación de JSON).

### Fase 2: Automatización y Resiliencia (GitHub Actions)
- [ ] Crear workflow `.github/workflows/ingest_news.yml` con disparador horario (`cron`) y manual (`workflow_dispatch`).
- [ ] Configurar manejo de errores parciales (si falla un RSS o una noticia, el pipeline continúa con las demás).
- [ ] Definir reglas de seguridad en `firebase/firestore.rules` e índices compuestos en `firebase/firestore.indexes.json`.
- [ ] Verificar ejecuciones completas en GitHub Actions monitoreando consumo de lecturas/escrituras en Firestore y uso de tokens.

### Fase 3: MVP de la Aplicación Móvil (Flutter)
- [ ] Inicializar proyecto Flutter y conectar con Firebase (`flutterfire configure`).
- [ ] Diseñar interfaz de tarjetas de lectura rápida (titular, 3 puntos clave, etiqueta de categoría, hora relativa y medio).
- [ ] Implementar consulta paginada a Firestore (carga incremental al hacer scroll) y *pull-to-refresh*.
- [ ] Implementar barra de filtros por categoría (Todas, Economía, Alertas urbanas, Deportes, Actualidad).
- [ ] Añadir botón de atribución para abrir la noticia completa en el navegador externo o Custom Tabs (`url_launcher`).
- [ ] Manejar estados de carga (*skeletons*), sin conexión y lista vacía.

### Fase 4: Monetización, Pulido y Cumplimiento
- [ ] Integrar `google_mobile_ads` e intercalar Banners / Native Ads cada *N* tarjetas usando IDs de prueba.
- [ ] Optimizar rendimiento de scroll, caché local de Firestore y modo oscuro/claro.
- [ ] Incorporar pantalla de información legal: política de privacidad, descargo de responsabilidad y créditos de fuentes.
- [ ] Verificar cumplimiento de políticas de Google Play (atribución de noticias, consentimiento de anuncios UMP/GDPR si aplica, seguridad de datos).

### Fase 5: Lanzamiento a Google Play y Evolución
- [ ] Configurar firma de release y generar Android App Bundle (`.aab`).
- [ ] Ejecutar pruebas cerradas en Google Play Console y validar anuncios reales en producción.
- [ ] Publicar versión `1.0.0` en Google Play Store.
- [ ] **Mejoras post-lanzamiento:** notificaciones push para alertas urbanas urgentes, guardado de noticias favoritas, búsqueda por palabra clave y versión iOS.
