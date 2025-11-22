# Estrategia de Implementación: Actualizar Etapa del Proceso de Entrevista

## Resumen Ejecutivo

Esta estrategia define el plan de implementación para la funcionalidad de actualización de etapa del proceso de entrevista de un candidato, siguiendo la arquitectura en capas existente (Domain → Application → Presentation) y manteniendo coherencia con los patrones establecidos en el proyecto.

## Análisis de Contexto

### Arquitectura Actual
- **Capa de Dominio**: Modelos que encapsulan la lógica de datos usando Prisma Client
- **Capa de Aplicación**: Servicios que contienen la lógica de negocio y validaciones
- **Capa de Presentación**: Controladores que manejan peticiones HTTP y respuestas
- **Validadores**: Funciones independientes para validación de datos de entrada

### Relaciones de Datos Identificadas
- `Application` → `Candidate` (candidateId)
- `Application` → `Position` (positionId)
- `Position` → `InterviewFlow` (interviewFlowId)
- `InterviewStep` → `InterviewFlow` (interviewFlowId)
- `Application` → `InterviewStep` (currentInterviewStep)

## Estrategia de Implementación

### Fase 1: Preparación y Validación de Datos

#### 1.1 Crear Validador de Datos de Actualización de Etapa
**Archivo**: `backend/src/application/validator.ts`

**Acciones**:
- Agregar función `validateUpdateStageData(data: any): void`
- Validar `applicationId`: número entero positivo, requerido
- Validar `interviewStepId`: número entero positivo, requerido
- Validar `notes`: opcional, string, máximo 500 caracteres
- Lanzar errores descriptivos para cada validación fallida

**Patrón a seguir**: Similar a `validateCandidateData`, con validaciones específicas para los campos requeridos.

---

### Fase 2: Servicio de Aplicación

#### 2.1 Crear Servicio de Aplicación
**Archivo**: `backend/src/application/services/applicationService.ts` (NUEVO)

**Responsabilidades**:
- Lógica de negocio para actualizar la etapa de una aplicación
- Validación de relaciones entre entidades
- Manejo de errores de negocio

**Métodos a implementar**:

1. **`validateInterviewStepForApplication`**
   - Parámetros: `applicationId: number, interviewStepId: number`
   - Retorna: `Promise<boolean>`
   - Lógica:
     - Obtener la aplicación con su posición
     - Obtener el InterviewStep con su InterviewFlow
     - Verificar que `position.interviewFlowId === interviewStep.interviewFlowId`
     - Retornar `true` si es válido, `false` en caso contrario

2. **`updateApplicationStage`**
   - Parámetros: `candidateId: number, applicationId: number, interviewStepId: number, notes?: string`
   - Retorna: `Promise<Application>`
   - Lógica:
     - Verificar existencia del candidato usando `Candidate.findOne(candidateId)`
     - Verificar existencia de la aplicación usando `Application.findOne(applicationId)`
     - Validar que `application.candidateId === candidateId`
     - Validar que el InterviewStep pertenece al mismo InterviewFlow usando `validateInterviewStepForApplication`
     - Actualizar la aplicación: `application.currentInterviewStep = interviewStepId`
     - Si `notes` está presente, actualizar `application.notes = notes`
     - Guardar usando `application.save()`
     - Obtener la aplicación actualizada con relaciones (position, interviewStep, interviewType)
     - Retornar la aplicación con todas las relaciones

**Manejo de Errores**:
- Candidato no encontrado → Lanzar `Error('Candidate not found')`
- Aplicación no encontrada → Lanzar `Error('Application not found or does not belong to this candidate')`
- InterviewStep inválido → Lanzar `Error('InterviewStep not found or does not belong to the position's interview flow')`
- Errores de Prisma → Capturar y lanzar errores descriptivos

**Consultas Prisma necesarias**:
- `Application.findOne` con `include: { position: { include: { interviewFlow: true } } }`
- `InterviewStep.findOne` con `include: { interviewFlow: true, interviewType: true }`
- `Application.save()` para actualizar

---

### Fase 3: Extensión del Modelo Application

#### 3.1 Mejorar el Modelo Application
**Archivo**: `backend/src/domain/models/Application.ts`

**Modificaciones**:
- Agregar método estático `findOneWithRelations(id: number)` que incluya:
  - `position` con `title`
  - `interviewStep` con `name`, `orderIndex`, e `interviewType` con `name`
- Verificar que el método `save()` actualiza correctamente `currentInterviewStep` y `notes`
- Agregar método estático `findByCandidateAndId(candidateId: number, applicationId: number)` para validar pertenencia

**Patrón a seguir**: Similar a `Position.findOne` y `InterviewStep.findOne`, pero con includes para relaciones.

---

### Fase 4: Controlador de Candidatos

#### 4.1 Agregar Función de Controlador
**Archivo**: `backend/src/presentation/controllers/candidateController.ts`

**Función**: `updateCandidateStage`

**Implementación**:
```typescript
export const updateCandidateStage = async (req: Request, res: Response) => {
    try {
        // 1. Validar ID del candidato
        const candidateId = parseInt(req.params.id);
        if (isNaN(candidateId)) {
            return res.status(400).json({ 
                error: 'Invalid request data',
                details: ['Candidate ID must be a valid integer']
            });
        }

        // 2. Validar datos del body
        try {
            validateUpdateStageData(req.body);
        } catch (validationError: any) {
            return res.status(400).json({
                error: 'Invalid request data',
                details: [validationError.message]
            });
        }

        // 3. Extraer datos
        const { applicationId, interviewStepId, notes } = req.body;

        // 4. Llamar al servicio
        const application = await updateApplicationStage(
            candidateId,
            applicationId,
            interviewStepId,
            notes
        );

        // 5. Formatear respuesta
        res.status(200).json({
            message: 'Stage updated successfully',
            data: {
                application: {
                    id: application.id,
                    positionId: application.positionId,
                    candidateId: application.candidateId,
                    applicationDate: application.applicationDate,
                    currentInterviewStep: application.currentInterviewStep,
                    notes: application.notes,
                    position: {
                        id: application.position?.id,
                        title: application.position?.title
                    },
                    interviewStep: {
                        id: application.interviewStep?.id,
                        name: application.interviewStep?.name,
                        orderIndex: application.interviewStep?.orderIndex,
                        interviewType: {
                            id: application.interviewStep?.interviewType?.id,
                            name: application.interviewStep?.interviewType?.name
                        }
                    }
                }
            }
        });
    } catch (error: unknown) {
        if (error instanceof Error) {
            // Manejar errores específicos
            if (error.message === 'Candidate not found') {
                return res.status(404).json({ error: error.message });
            }
            if (error.message === 'Application not found or does not belong to this candidate') {
                return res.status(404).json({ error: error.message });
            }
            if (error.message === 'InterviewStep not found or does not belong to the position's interview flow') {
                return res.status(404).json({ error: error.message });
            }
            // Otros errores
            return res.status(500).json({
                error: 'Internal server error',
                message: error.message
            });
        }
        return res.status(500).json({
            error: 'Internal server error',
            message: 'An unexpected error occurred while updating the stage'
        });
    }
};
```

**Patrón a seguir**: Similar a `getCandidateById`, con validación de parámetros y manejo de errores específicos.

---

### Fase 5: Rutas

#### 5.1 Agregar Ruta PUT
**Archivo**: `backend/src/routes/candidateRoutes.ts`

**Modificación**:
- Importar `updateCandidateStage` del controlador
- Agregar ruta: `router.put('/:id/stage', updateCandidateStage);`

**Orden sugerido**: Después de `router.get('/:id', getCandidateById);` para mantener coherencia.

---

### Fase 6: Documentación de API (Opcional pero Recomendado)

#### 6.1 Actualizar Especificación OpenAPI
**Archivo**: `backend/api-spec.yaml`

**Acciones**:
- Agregar especificación para `PUT /candidates/{id}/stage`
- Incluir:
  - Descripción del endpoint
  - Parámetros de path (`id`)
  - Request body schema
  - Respuestas posibles (200, 400, 404, 500)
  - Ejemplos de request y response

---

## Listado Resumido de Pasos

### Paso 1: Validación de Datos
- [ ] Crear función `validateUpdateStageData` en `validator.ts`
- [ ] Validar `applicationId` (entero positivo, requerido)
- [ ] Validar `interviewStepId` (entero positivo, requerido)
- [ ] Validar `notes` (opcional, string, max 500 caracteres)

### Paso 2: Modelo Application
- [ ] Agregar método `findOneWithRelations` al modelo Application
- [ ] Agregar método `findByCandidateAndId` al modelo Application
- [ ] Verificar que `save()` actualiza correctamente `currentInterviewStep` y `notes`

### Paso 3: Servicio de Aplicación
- [ ] Crear archivo `applicationService.ts`
- [ ] Implementar `validateInterviewStepForApplication`
- [ ] Implementar `updateApplicationStage`
- [ ] Manejar errores de negocio (candidato no encontrado, aplicación no encontrada, etc.)
- [ ] Retornar aplicación con relaciones completas

### Paso 4: Controlador
- [ ] Agregar función `updateCandidateStage` en `candidateController.ts`
- [ ] Validar ID del candidato
- [ ] Validar datos del body usando `validateUpdateStageData`
- [ ] Llamar al servicio `updateApplicationStage`
- [ ] Formatear respuesta según especificación
- [ ] Manejar errores y retornar códigos HTTP apropiados

### Paso 5: Rutas
- [ ] Importar `updateCandidateStage` en `candidateRoutes.ts`
- [ ] Agregar ruta `PUT /:id/stage`

### Paso 6: Documentación
- [ ] Actualizar `api-spec.yaml` con especificación del endpoint (opcional)
- [ ] Agregar comentarios JSDoc a funciones públicas

### Paso 7: Testing (Recomendado)
- [ ] Tests unitarios para `validateUpdateStageData`
- [ ] Tests unitarios para `updateApplicationStage`
- [ ] Tests de integración para el endpoint completo
- [ ] Tests de casos edge (aplicación inexistente, interviewStep inválido, etc.)

---

## Consideraciones Técnicas

### Validación de Relaciones
La validación más crítica es verificar que el `InterviewStep` pertenece al mismo `InterviewFlow` que la posición de la aplicación. Esto requiere:
1. Obtener la aplicación con su posición e `interviewFlowId`
2. Obtener el `InterviewStep` con su `interviewFlowId`
3. Comparar ambos `interviewFlowId`

### Consultas Prisma Optimizadas
Usar `include` para obtener relaciones en una sola consulta:
```typescript
const application = await prisma.application.findUnique({
    where: { id: applicationId },
    include: {
        position: {
            include: {
                interviewFlow: true
            }
        }
    }
});
```

### Manejo de Errores
- Errores de validación → 400 Bad Request
- Recursos no encontrados → 404 Not Found
- Errores de servidor → 500 Internal Server Error
- Mensajes de error descriptivos pero sin exponer información sensible

### Tipos TypeScript
Definir interfaces para:
- Request body: `UpdateStageRequest`
- Response: `UpdateStageResponse`
- Parámetros de función

---

## Criterios de Éxito

✅ **Funcionalidad**:
- El endpoint acepta peticiones PUT a `/candidates/:id/stage`
- Actualiza correctamente `currentInterviewStep` y `notes` en la tabla `Application`
- Retorna la aplicación actualizada con relaciones en la respuesta 200

✅ **Validaciones**:
- Valida ID del candidato
- Valida existencia del candidato
- Valida existencia y pertenencia de la aplicación
- Valida existencia y pertenencia del InterviewStep al InterviewFlow
- Valida formato y longitud de `notes`

✅ **Arquitectura**:
- Sigue el patrón de capas (domain → application → presentation)
- Lógica de negocio en el servicio, no en el controlador
- Código tipado correctamente con TypeScript
- Manejo apropiado de errores de Prisma

✅ **Calidad**:
- Código limpio y mantenible
- Comentarios JSDoc en funciones públicas
- Consistente con el código existente

---

## Orden de Implementación Recomendado

1. **Validación** (Paso 1) - Base para todas las demás capas
2. **Modelo** (Paso 2) - Necesario para el servicio
3. **Servicio** (Paso 3) - Lógica de negocio central
4. **Controlador** (Paso 4) - Orquesta las llamadas
5. **Rutas** (Paso 5) - Expone el endpoint
6. **Documentación** (Paso 6) - Documenta la funcionalidad
7. **Testing** (Paso 7) - Valida la implementación

---

## Notas Finales

- **Coherencia**: Seguir los patrones establecidos en `candidateService.ts` y `candidateController.ts`
- **Reutilización**: Aprovechar métodos existentes de los modelos cuando sea posible
- **Performance**: Usar `include` de Prisma para evitar consultas N+1
- **Seguridad**: En producción, considerar agregar autenticación y autorización
- **Auditoría**: Considerar agregar logs para trazabilidad de cambios de etapa

---

**Estimación Total**: 3-5 horas (desarrollo, tests y documentación)

**Prioridad**: Alta - Funcionalidad core del sistema de reclutamiento

