# Historia de Usuario: Actualizar Etapa del Proceso de Entrevista de un Candidato

## Descripción General

Como **reclutador**, necesito **actualizar la etapa del proceso de entrevista** en la que se encuentra un candidato específico para una aplicación determinada, de manera que pueda **gestionar el progreso del candidato** a través del flujo de selección.

## Contexto Técnico

El sistema permite que un candidato tenga múltiples aplicaciones a diferentes posiciones. Cada aplicación tiene asociada una etapa actual del proceso de entrevista (`currentInterviewStep`), que referencia a un `InterviewStep` dentro del `InterviewFlow` de la posición.

## Especificación Técnica

### Endpoint

```
PUT /candidates/:id/stage
```

### Parámetros de URL

| Parámetro | Tipo | Descripción | Validación |
|-----------|------|-------------|------------|
| `id` | `integer` | ID del candidato | Requerido, debe ser un número entero válido, debe existir en la base de datos |

### Request Body

```json
{
  "applicationId": 1,
  "interviewStepId": 5,
  "notes": "Candidato avanzó a la siguiente etapa después de la entrevista técnica"
}
```

#### Campos del Request Body

| Campo | Tipo | Descripción | Requerido | Validación |
|-------|------|-------------|-----------|------------|
| `applicationId` | `integer` | ID de la aplicación a actualizar | **Sí** | Debe existir, debe pertenecer al candidato especificado |
| `interviewStepId` | `integer` | ID del paso de entrevista (InterviewStep) al que se moverá | **Sí** | Debe existir, debe pertenecer al mismo InterviewFlow de la posición de la aplicación |
| `notes` | `string` | Notas adicionales sobre el cambio de etapa | No | Máximo 500 caracteres |

### Validaciones de Negocio

1. **Existencia del candidato**: El candidato con el ID proporcionado debe existir en la base de datos.
2. **Existencia de la aplicación**: La aplicación con el `applicationId` debe existir y pertenecer al candidato especificado.
3. **Validez del InterviewStep**: El `interviewStepId` debe:
   - Existir en la base de datos
   - Pertenecer al mismo `InterviewFlow` que la posición asociada a la aplicación
   - Ser un paso válido dentro del flujo (no necesariamente secuencial, pero debe ser parte del flujo)
4. **Integridad de datos**: Todos los campos requeridos deben estar presentes y en el formato correcto.

### Respuestas HTTP

#### 200 OK - Actualización Exitosa

```json
{
  "message": "Stage updated successfully",
  "data": {
    "application": {
      "id": 1,
      "positionId": 3,
      "candidateId": 5,
      "applicationDate": "2024-01-15T10:00:00Z",
      "currentInterviewStep": 5,
      "notes": "Candidato avanzó a la siguiente etapa después de la entrevista técnica",
      "position": {
        "id": 3,
        "title": "Senior Developer"
      },
      "interviewStep": {
        "id": 5,
        "name": "Technical Interview",
        "orderIndex": 2,
        "interviewType": {
          "id": 2,
          "name": "Technical"
        }
      }
    }
  }
}
```

#### 400 Bad Request - Datos Inválidos

```json
{
  "error": "Invalid request data",
  "details": [
    "applicationId is required",
    "interviewStepId must be a valid integer"
  ]
}
```

#### 404 Not Found - Candidato o Recurso No Encontrado

```json
{
  "error": "Candidate not found"
}
```

O

```json
{
  "error": "Application not found or does not belong to this candidate"
}
```

O

```json
{
  "error": "InterviewStep not found or does not belong to the position's interview flow"
}
```

#### 500 Internal Server Error

```json
{
  "error": "Internal server error",
  "message": "An unexpected error occurred while updating the stage"
}
```

## Archivos a Modificar

### 1. Servicio de Aplicación (Nuevo)
**Archivo**: `backend/src/application/services/applicationService.ts`

**Responsabilidad**: 
- Lógica de negocio para actualizar la etapa de una aplicación
- Validación de que el InterviewStep pertenece al mismo InterviewFlow
- Validación de que la aplicación pertenece al candidato

**Métodos a implementar**:
- `updateApplicationStage(candidateId: number, applicationId: number, interviewStepId: number, notes?: string): Promise<Application>`
- `validateInterviewStepForApplication(applicationId: number, interviewStepId: number): Promise<boolean>`

### 2. Controlador de Candidatos
**Archivo**: `backend/src/presentation/controllers/candidateController.ts`

**Modificaciones**:
- Agregar función `updateCandidateStage` que:
  - Valida el ID del candidato
  - Extrae y valida los datos del request body
  - Llama al servicio correspondiente
  - Maneja errores y retorna respuestas apropiadas

### 3. Rutas de Candidatos
**Archivo**: `backend/src/routes/candidateRoutes.ts`

**Modificaciones**:
- Agregar ruta `PUT /:id/stage` que apunte al controlador `updateCandidateStage`

### 4. Validador (Opcional pero Recomendado)
**Archivo**: `backend/src/application/validator.ts`

**Modificaciones**:
- Agregar función `validateUpdateStageData(data: any): void` que valide:
  - `applicationId` es un número entero positivo
  - `interviewStepId` es un número entero positivo
  - `notes` es opcional pero si existe debe ser string y máximo 500 caracteres

### 5. Modelo de Aplicación (Si es necesario)
**Archivo**: `backend/src/domain/models/Application.ts`

**Modificaciones**:
- Verificar que el método `save()` maneje correctamente la actualización del `currentInterviewStep`
- Agregar método estático para validar relación InterviewStep-Application si no existe

### 6. Especificación de API (Opcional pero Recomendado)
**Archivo**: `backend/api-spec.yaml`

**Modificaciones**:
- Agregar especificación OpenAPI para el nuevo endpoint `PUT /candidates/:id/stage`

## Estructura de Datos

### Tabla Principal: `Application`

| Campo a Actualizar | Tipo | Descripción |
|-------------------|------|-------------|
| `currentInterviewStep` | `Int` | ID del InterviewStep al que se mueve la aplicación |
| `notes` | `String?` | Notas adicionales (opcional) |

### Relaciones a Validar

1. **Application → Candidate**: `application.candidateId === candidate.id`
2. **Application → Position**: `application.positionId === position.id`
3. **Position → InterviewFlow**: `position.interviewFlowId === interviewFlow.id`
4. **InterviewStep → InterviewFlow**: `interviewStep.interviewFlowId === interviewFlow.id`

## Criterios de Aceptación

### ✅ Funcionalidad Básica

- [ ] El endpoint acepta una petición PUT a `/candidates/:id/stage` con `applicationId` e `interviewStepId` en el body
- [ ] Actualiza correctamente el campo `currentInterviewStep` en la tabla `Application`
- [ ] Actualiza el campo `notes` si se proporciona
- [ ] Retorna la aplicación actualizada con información relacionada (position, interviewStep) en la respuesta 200

### ✅ Validaciones

- [ ] Retorna 400 si el `id` del candidato no es un número válido
- [ ] Retorna 404 si el candidato no existe
- [ ] Retorna 404 si la aplicación no existe o no pertenece al candidato
- [ ] Retorna 404 si el `interviewStepId` no existe
- [ ] Retorna 400 si el `interviewStepId` no pertenece al mismo `InterviewFlow` de la posición de la aplicación
- [ ] Retorna 400 si falta algún campo requerido (`applicationId` o `interviewStepId`)
- [ ] Retorna 400 si `notes` excede 500 caracteres

### ✅ Manejo de Errores

- [ ] Maneja errores de base de datos (conexión, transacciones fallidas)
- [ ] Retorna mensajes de error descriptivos y consistentes
- [ ] No expone información sensible en los mensajes de error

### ✅ Arquitectura y Código

- [ ] Sigue el patrón de arquitectura en capas (domain → application → presentation)
- [ ] La lógica de negocio está en el servicio, no en el controlador
- [ ] El código está tipado correctamente con TypeScript
- [ ] Se manejan los errores de Prisma apropiadamente

### ✅ Documentación

- [ ] El endpoint está documentado en `api-spec.yaml` (opcional pero recomendado)
- [ ] El código incluye comentarios JSDoc para funciones públicas

### ✅ Testing (Recomendado)

- [ ] Tests unitarios para el servicio
- [ ] Tests de integración para el endpoint completo
- [ ] Tests de casos edge (aplicación inexistente, interviewStep inválido, etc.)

## Ejemplo de Implementación Sugerida

### Flujo de Ejecución

1. **Controlador** (`candidateController.ts`):
   - Valida que `id` sea un número
   - Extrae `applicationId`, `interviewStepId`, y `notes` del body
   - Llama al servicio `updateApplicationStage`

2. **Servicio** (`applicationService.ts`):
   - Verifica que el candidato existe
   - Verifica que la aplicación existe y pertenece al candidato
   - Verifica que el InterviewStep existe y pertenece al mismo InterviewFlow
   - Actualiza la aplicación usando el modelo `Application`
   - Retorna la aplicación actualizada con relaciones

3. **Modelo** (`Application.ts`):
   - Actualiza los campos en la base de datos usando Prisma
   - Maneja errores de Prisma y los convierte en errores de dominio

## Notas Adicionales

- **Consideración de Performance**: Si un candidato tiene muchas aplicaciones, considerar agregar un índice en `Application.candidateId` (probablemente ya existe por la FK)
- **Auditoría**: Considerar agregar un log o historial de cambios de etapa para trazabilidad futura
- **Transacciones**: Si en el futuro se requiere actualizar múltiples tablas, considerar usar transacciones de Prisma
- **Seguridad**: En producción, considerar agregar autenticación y autorización para verificar que el usuario tiene permisos para actualizar etapas

## Prioridad

**Alta** - Funcionalidad core del sistema de reclutamiento

## Estimación

**3-5 horas** (incluyendo desarrollo, tests y documentación)

