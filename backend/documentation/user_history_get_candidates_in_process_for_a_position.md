# Historia de Usuario: Obtener Candidatos en Proceso por Posición

## Descripción General

Como **reclutador o gestor de talento**, necesito **consultar todos los candidatos que están actualmente en proceso de selección para una posición específica**, para poder **evaluar el estado del proceso de reclutamiento, identificar candidatos destacados por su puntuación y tomar decisiones informadas sobre el avance de las candidaturas**.

## Contexto Técnico

El sistema permite que múltiples candidatos apliquen a una misma posición. Cada aplicación (`Application`) tiene asociada una etapa actual del proceso de entrevista (`currentInterviewStep`), que referencia a un `InterviewStep` dentro del `InterviewFlow` de la posición. Además, cada candidato puede tener múltiples entrevistas (`Interview`) asociadas a su aplicación, cada una con una puntuación (`score`).

## Especificación Técnica

### Endpoint

```
GET /positions/:id/candidates
```

### Parámetros de URL

| Parámetro | Tipo | Descripción | Validación |
|-----------|------|-------------|------------|
| `id` | `integer` | ID de la posición | Requerido, debe ser un número entero positivo, debe existir en la base de datos |

### Request Body

No requiere body.

### Ejemplo de Request

```http
GET /positions/1/candidates HTTP/1.1
Host: localhost:3010
Content-Type: application/json
```

## Respuestas HTTP

### 200 OK - Respuesta Exitosa

```json
{
  "data": [
    {
      "fullName": "Juan Pérez García",
      "currentInterviewStep": "Entrevista Técnica",
      "averageScore": 8.5
    },
    {
      "fullName": "María López Sánchez",
      "currentInterviewStep": "Entrevista Inicial",
      "averageScore": 7.2
    },
    {
      "fullName": "Carlos Rodríguez Martínez",
      "currentInterviewStep": "Evaluación Final",
      "averageScore": 0
    }
  ],
  "meta": {
    "positionId": 1,
    "totalCandidates": 3
  }
}
```

#### Campos de Respuesta

| Campo | Tipo | Descripción | Fuente de Datos |
|-------|------|-------------|-----------------|
| `data` | `array` | Lista de candidatos en proceso | - |
| `data[].fullName` | `string` | Nombre completo del candidato (firstName + lastName) | Tabla `Candidate` |
| `data[].currentInterviewStep` | `string` | Nombre de la fase actual del proceso de entrevistas | Tabla `InterviewStep` (vía `Application`) |
| `data[].averageScore` | `number` | Puntuación media de todas las entrevistas realizadas. Valor decimal con 2 decimales. Si no hay entrevistas, retorna `0` | Tabla `Interview` (promedio de `score`) |
| `meta.positionId` | `integer` | ID de la posición consultada | Parámetro de ruta |
| `meta.totalCandidates` | `integer` | Total de candidatos en proceso para esta posición | Conteo de resultados |

### 400 Bad Request - ID Inválido

```json
{
  "error": "Invalid request data",
  "details": ["Position ID must be a valid positive integer"]
}
```

### 404 Not Found - Posición No Encontrada

```json
{
  "error": "Position not found"
}
```

### 404 Not Found - Sin Candidatos en Proceso

```json
{
  "data": [],
  "meta": {
    "positionId": 1,
    "totalCandidates": 0
  }
}
```

**Nota:** Si no hay candidatos en proceso, se retorna un array vacío con código 200, no 404.

### 500 Internal Server Error

```json
{
  "error": "Internal server error",
  "message": "An unexpected error occurred while retrieving candidates"
}
```

## Lógica de Negocio

### Consulta SQL

La implementación debe utilizar la consulta SQL documentada en `backend/documentation/query_get_candidates_in_process_for_a_position.md`:

```sql
SELECT 
    CONCAT(c."firstName", ' ', c."lastName") AS nombre_completo,
    istep.name AS current_interview_step,
    COALESCE(AVG(i.score), 0) AS puntuacion_media
FROM 
    "Application" a
INNER JOIN 
    "Candidate" c ON a."candidateId" = c.id
INNER JOIN 
    "InterviewStep" istep ON a."currentInterviewStep" = istep.id
LEFT JOIN 
    "Interview" i ON a.id = i."applicationId"
WHERE 
    a."positionId" = :positionId
GROUP BY 
    c.id,
    c."firstName",
    c."lastName",
    istep.name
ORDER BY 
    puntuacion_media DESC;
```

### Reglas de Negocio

1. **Solo candidatos en proceso:** Se consideran únicamente las aplicaciones que tienen un `currentInterviewStep` asignado (no nulo)
2. **Cálculo de puntuación:** La puntuación media se calcula sobre todas las entrevistas asociadas a la aplicación del candidato
3. **Ordenamiento:** Los resultados siempre se ordenan por puntuación media descendente
4. **Manejo de casos vacíos:** Si no hay candidatos, se retorna un array vacío (no un error)
5. **Valores por defecto:** Si un candidato no tiene entrevistas, `averageScore` debe ser `0` (usando `COALESCE`)
6. **Precisión decimal:** El `averageScore` debe redondearse a 2 decimales

### Validaciones de Negocio

1. **Existencia de la posición**: La posición con el ID proporcionado debe existir en la base de datos.
2. **Integridad de datos**: La consulta debe manejar correctamente casos donde:
   - Un candidato no tiene entrevistas (retornar 0)
   - Una aplicación no tiene `currentInterviewStep` (no incluir en resultados)
   - Una posición no tiene aplicaciones (retornar array vacío)

## Archivos a Modificar/Crear

### 1. Servicio de Aplicación
**Archivo**: `backend/src/application/services/applicationService.ts`

**Acciones**:
- Crear función `getCandidatesInProcessByPosition(positionId: number)`
- Implementar la consulta SQL usando Prisma `$queryRaw` o método equivalente
- Validar que la posición existe antes de ejecutar la consulta
- Manejar errores de base de datos
- Formatear los resultados según la estructura de respuesta esperada

**Método a implementar**:
```typescript
getCandidatesInProcessByPosition(positionId: number): Promise<{
  fullName: string;
  currentInterviewStep: string;
  averageScore: number;
}[]>
```

**Dependencias**:
- `@prisma/client` para ejecutar consultas SQL
- Modelo `Position` para validar existencia

### 2. Controlador de Posiciones (Nuevo)
**Archivo**: `backend/src/presentation/controllers/positionController.ts` (CREAR)

**Acciones**:
- Crear función `getCandidatesInProcess`
- Validar parámetro `id` (debe ser número entero positivo)
- Llamar al servicio de aplicación
- Formatear respuesta según estructura definida (incluyendo `meta`)
- Manejar errores y códigos HTTP apropiados

**Estructura sugerida**:
```typescript
export const getCandidatesInProcess = async (req: Request, res: Response) => {
  // 1. Validar ID de posición
  // 2. Llamar al servicio
  // 3. Formatear respuesta con data y meta
  // 4. Manejo de errores
}
```

### 3. Rutas de Posiciones (Nuevo)
**Archivo**: `backend/src/routes/positionRoutes.ts` (CREAR)

**Acciones**:
- Crear router de Express
- Definir ruta: `router.get('/:id/candidates', getCandidatesInProcess)`
- Exportar router por defecto

### 4. Registro de Rutas en Aplicación Principal
**Archivo**: `backend/src/index.ts`

**Modificaciones**:
- Importar `positionRoutes`
- Registrar ruta: `app.use('/positions', positionRoutes)`

**Ubicación sugerida**: Después de `app.use('/candidates', candidateRoutes);`

### 5. Documentación API (Opcional pero Recomendado)
**Archivo**: `backend/api-spec.yaml`

**Acciones**:
- Agregar especificación OpenAPI para `GET /positions/{id}/candidates`
- Incluir descripción, parámetros, respuestas y ejemplos

## Estructura de Datos

### Tablas Involucradas

| Tabla | Campos Utilizados | Relación |
|-------|-------------------|----------|
| `Application` | `id`, `positionId`, `candidateId`, `currentInterviewStep` | Tabla principal |
| `Candidate` | `id`, `firstName`, `lastName` | JOIN con Application |
| `InterviewStep` | `id`, `name` | JOIN con Application |
| `Interview` | `applicationId`, `score` | LEFT JOIN con Application |

### Consulta de Validación

Antes de ejecutar la consulta principal, se debe validar que la posición existe:

```typescript
const position = await Position.findOne(positionId);
if (!position) {
  throw new Error('Position not found');
}
```

## Criterios de Aceptación

### ✅ Funcionalidad Básica

- [ ] El endpoint acepta una petición GET a `/positions/:id/candidates`
- [ ] Retorna correctamente todos los candidatos en proceso para una posición válida
- [ ] Los candidatos se ordenan por puntuación media descendente
- [ ] La puntuación media se calcula correctamente como promedio de todas las entrevistas
- [ ] Los candidatos sin entrevistas muestran `averageScore: 0`
- [ ] El nombre completo se construye correctamente como `firstName + " " + lastName`
- [ ] El campo `currentInterviewStep` muestra el nombre de la fase actual
- [ ] El campo `averageScore` tiene máximo 2 decimales

### ✅ Validaciones

- [ ] Se valida que el `id` sea un número entero positivo
- [ ] Se retorna error 400 si el `id` no es válido
- [ ] Se retorna error 404 si la posición no existe
- [ ] Se retorna array vacío (200) si no hay candidatos en proceso
- [ ] Se manejan errores de base de datos con código 500

### ✅ Estructura de Respuesta

- [ ] La respuesta sigue exactamente la estructura JSON definida
- [ ] El campo `data` es un array (puede estar vacío)
- [ ] Cada elemento de `data` contiene `fullName`, `currentInterviewStep`, y `averageScore`
- [ ] El campo `meta` incluye `positionId` y `totalCandidates`
- [ ] Todos los campos requeridos están presentes

### ✅ Código y Arquitectura

- [ ] El código sigue la arquitectura de capas del proyecto (routes → controllers → services)
- [ ] Se utiliza la consulta SQL documentada
- [ ] El código está en TypeScript con tipos apropiados
- [ ] Se manejan errores de forma consistente con otros endpoints
- [ ] No hay código duplicado
- [ ] Se valida la existencia de la posición antes de ejecutar la consulta

### ✅ Testing (Opcional pero Recomendado)

- [ ] Se puede probar el endpoint con curl o Postman
- [ ] Se verifica el comportamiento con datos de prueba
- [ ] Se valida el ordenamiento por puntuación
- [ ] Se prueba el caso de candidatos sin entrevistas
- [ ] Se prueba el caso de posición sin candidatos

## Ejemplos de Pruebas

### Prueba 1: Obtener candidatos para posición válida

```bash
curl -X GET http://localhost:3010/positions/1/candidates \
  -H "Content-Type: application/json"
```

**Respuesta esperada**: Array de candidatos ordenados por puntuación descendente.

### Prueba 2: Validar ID inválido

```bash
curl -X GET http://localhost:3010/positions/abc/candidates \
  -H "Content-Type: application/json"
```

**Respuesta esperada**: 400 Bad Request con mensaje de error.

### Prueba 3: Posición inexistente

```bash
curl -X GET http://localhost:3010/positions/99999/candidates \
  -H "Content-Type: application/json"
```

**Respuesta esperada**: 404 Not Found.

### Prueba 4: Posición sin candidatos

```bash
curl -X GET http://localhost:3010/positions/2/candidates \
  -H "Content-Type: application/json"
```

**Respuesta esperada**: 200 OK con `data: []` y `totalCandidates: 0`.

## Notas Técnicas

### Implementación de la Consulta SQL

1. **Prisma $queryRaw**: Usar `prisma.$queryRaw` para ejecutar la consulta SQL raw:
   ```typescript
   const results = await prisma.$queryRaw`
     SELECT 
       CONCAT(c."firstName", ' ', c."lastName") AS nombre_completo,
       istep.name AS current_interview_step,
       COALESCE(AVG(i.score), 0) AS puntuacion_media
     FROM "Application" a
     INNER JOIN "Candidate" c ON a."candidateId" = c.id
     INNER JOIN "InterviewStep" istep ON a."currentInterviewStep" = istep.id
     LEFT JOIN "Interview" i ON a.id = i."applicationId"
     WHERE a."positionId" = ${positionId}
     GROUP BY c.id, c."firstName", c."lastName", istep.name
     ORDER BY puntuacion_media DESC
   `;
   ```

2. **Mapeo de Resultados**: Mapear los resultados de la consulta a la estructura esperada:
   ```typescript
   const formattedResults = results.map((row: any) => ({
     fullName: row.nombre_completo,
     currentInterviewStep: row.current_interview_step,
     averageScore: Math.round(parseFloat(row.puntuacion_media) * 100) / 100
   }));
   ```

### Tipos TypeScript

Se recomienda crear interfaces para la respuesta:

```typescript
interface CandidateInProcess {
  fullName: string;
  currentInterviewStep: string;
  averageScore: number;
}

interface GetCandidatesResponse {
  data: CandidateInProcess[];
  meta: {
    positionId: number;
    totalCandidates: number;
  };
}
```

### Precisión Decimal

El `averageScore` debe redondearse a 2 decimales usando:
```typescript
Math.round(score * 100) / 100
```

### Performance

- Considerar índices en la base de datos para `Application.positionId` y `Application.currentInterviewStep` si no existen
- La consulta SQL está optimizada con JOINs apropiados

### Consistencia

- Seguir el mismo patrón de manejo de errores y estructura de respuesta que `getCandidateById` y `updateCandidateStage`
- Usar los mismos códigos HTTP y formatos de error que otros endpoints

## Orden de Implementación Recomendado

1. **Servicio** (Paso 1) - Implementar la lógica de negocio y consulta SQL
2. **Controlador** (Paso 2) - Crear el controlador con validaciones y formateo de respuesta
3. **Rutas** (Paso 3) - Crear el router y definir la ruta
4. **Integración** (Paso 4) - Registrar la ruta en `index.ts`
5. **Documentación** (Paso 5) - Actualizar `api-spec.yaml` (opcional)
6. **Testing** (Paso 6) - Probar el endpoint con diferentes escenarios

## Prioridad

**Alta** - Funcionalidad core para gestión de procesos de selección

## Estimación

**Tiempo estimado:** 4-6 horas
- Servicio: 1-2 horas
- Controlador: 1 hora
- Rutas e integración: 30 minutos
- Testing y ajustes: 1-2 horas
- Documentación: 30 minutos

