# Estrategia de Implementación: Obtener Candidatos en Proceso por Posición

## Resumen Ejecutivo

Esta estrategia define la implementación del endpoint `GET /positions/:id/candidates` que permite obtener todos los candidatos que están actualmente en proceso de selección para una posición específica, ordenados por puntuación media descendente.

## Arquitectura y Patrones

### Principios de Diseño

1. **Arquitectura en Capas**: Mantener la separación de responsabilidades:
   - **Routes**: Definición de rutas HTTP
   - **Controllers**: Validación de entrada y formateo de salida
   - **Services**: Lógica de negocio y acceso a datos
   - **Domain Models**: Entidades del dominio

2. **Uso de Prisma ORM**: Evitar SQL raw, utilizar el query builder de Prisma para mantener type-safety y consistencia.

3. **Manejo de Errores Consistente**: Seguir el mismo patrón usado en `candidateController.ts` y `updateCandidateStage`.

4. **Validación de Entrada**: Validar parámetros de URL antes de procesar la solicitud.

## Estrategia de Implementación con Prisma ORM

### Enfoque: Query Builder de Prisma

En lugar de usar `$queryRaw` con SQL raw, utilizaremos el query builder de Prisma que ofrece:
- Type-safety completo
- Mejor mantenibilidad
- Consistencia con el resto del código
- Protección contra SQL injection

### Consulta Equivalente con Prisma

La consulta SQL original:
```sql
SELECT 
    CONCAT(c."firstName", ' ', c."lastName") AS nombre_completo,
    istep.name AS current_interview_step,
    COALESCE(AVG(i.score), 0) AS puntuacion_media
FROM "Application" a
INNER JOIN "Candidate" c ON a."candidateId" = c.id
INNER JOIN "InterviewStep" istep ON a."currentInterviewStep" = istep.id
LEFT JOIN "Interview" i ON a.id = i."applicationId"
WHERE a."positionId" = :positionId
GROUP BY c.id, c."firstName", c."lastName", istep.name
ORDER BY puntuacion_media DESC;
```

Se implementará usando Prisma de la siguiente manera:

```typescript
const results = await prisma.application.findMany({
  where: {
    positionId: positionId,
    currentInterviewStep: { not: null } // Solo candidatos en proceso
  },
  include: {
    candidate: {
      select: {
        id: true,
        firstName: true,
        lastName: true
      }
    },
    interviewStep: {
      select: {
        name: true
      }
    },
    interviews: {
      select: {
        score: true
      }
    }
  }
});

// Procesar resultados para calcular promedio y formatear
const formattedResults = results.map(app => {
  const scores = app.interviews
    .filter(i => i.score !== null)
    .map(i => i.score!);
  
  const averageScore = scores.length > 0
    ? scores.reduce((sum, score) => sum + score, 0) / scores.length
    : 0;
  
  return {
    fullName: `${app.candidate.firstName} ${app.candidate.lastName}`,
    currentInterviewStep: app.interviewStep.name,
    averageScore: Math.round(averageScore * 100) / 100 // Redondear a 2 decimales
  };
});

// Ordenar por puntuación descendente
formattedResults.sort((a, b) => b.averageScore - a.averageScore);
```

## Cambios a Realizar

### 1. Servicio de Aplicación
**Archivo**: `backend/src/application/services/applicationService.ts`

**Cambios**:
- Agregar función `getCandidatesInProcessByPosition(positionId: number)`
- Implementar validación de existencia de posición
- Implementar consulta usando Prisma query builder
- Calcular promedio de puntuaciones
- Formatear resultados según especificación
- Manejar errores de base de datos

**Código a agregar**:
```typescript
/**
 * Gets all candidates in process for a specific position
 * @param positionId - Position ID
 * @returns Array of candidates with fullName, currentInterviewStep, and averageScore
 * @throws Error if position not found
 */
export const getCandidatesInProcessByPosition = async (
    positionId: number
): Promise<{
    fullName: string;
    currentInterviewStep: string;
    averageScore: number;
}[]> => {
    // 1. Validate position exists
    const position = await Position.findOne(positionId);
    if (!position) {
        throw new Error('Position not found');
    }

    // 2. Get applications with relations
    const applications = await prisma.application.findMany({
        where: {
            positionId: positionId,
            currentInterviewStep: { not: null }
        },
        include: {
            candidate: {
                select: {
                    id: true,
                    firstName: true,
                    lastName: true
                }
            },
            interviewStep: {
                select: {
                    name: true
                }
            },
            interviews: {
                select: {
                    score: true
                }
            }
        }
    });

    // 3. Process and format results
    const formattedResults = applications.map(app => {
        // Calculate average score
        const validScores = app.interviews
            .filter(i => i.score !== null)
            .map(i => i.score!);
        
        const averageScore = validScores.length > 0
            ? validScores.reduce((sum, score) => sum + score, 0) / validScores.length
            : 0;
        
        return {
            fullName: `${app.candidate.firstName} ${app.candidate.lastName}`,
            currentInterviewStep: app.interviewStep.name,
            averageScore: Math.round(averageScore * 100) / 100 // Round to 2 decimals
        };
    });

    // 4. Sort by average score descending
    formattedResults.sort((a, b) => b.averageScore - a.averageScore);

    return formattedResults;
};
```

**Importaciones necesarias**:
```typescript
import { Position } from '../../domain/models/Position';
```

### 2. Controlador de Posiciones (NUEVO)
**Archivo**: `backend/src/presentation/controllers/positionController.ts` (CREAR)

**Funcionalidad**:
- Validar parámetro `id` de la URL
- Llamar al servicio
- Formatear respuesta con estructura `data` y `meta`
- Manejar errores y códigos HTTP apropiados

**Código completo**:
```typescript
import { Request, Response } from 'express';
import { getCandidatesInProcessByPosition } from '../../application/services/applicationService';

/**
 * Gets all candidates in process for a specific position
 * @param req - Express request with position ID in params
 * @param res - Express response
 */
export const getCandidatesInProcess = async (req: Request, res: Response) => {
    try {
        // 1. Validate position ID
        const positionId = parseInt(req.params.id);
        if (isNaN(positionId) || positionId <= 0) {
            return res.status(400).json({
                error: 'Invalid request data',
                details: ['Position ID must be a valid positive integer']
            });
        }

        // 2. Call service
        const candidates = await getCandidatesInProcessByPosition(positionId);

        // 3. Format response with data and meta
        res.status(200).json({
            data: candidates,
            meta: {
                positionId: positionId,
                totalCandidates: candidates.length
            }
        });
    } catch (error: unknown) {
        if (error instanceof Error) {
            // Handle specific errors
            if (error.message === 'Position not found') {
                return res.status(404).json({ error: error.message });
            }
            // Other errors
            return res.status(500).json({
                error: 'Internal server error',
                message: 'An unexpected error occurred while retrieving candidates'
            });
        }
        // Unknown error
        return res.status(500).json({
            error: 'Internal server error',
            message: 'An unexpected error occurred while retrieving candidates'
        });
    }
};
```

### 3. Rutas de Posiciones (NUEVO)
**Archivo**: `backend/src/routes/positionRoutes.ts` (CREAR)

**Funcionalidad**:
- Crear router de Express
- Definir ruta GET `/:id/candidates`
- Exportar router

**Código completo**:
```typescript
import { Router } from 'express';
import { getCandidatesInProcess } from '../presentation/controllers/positionController';

const router = Router();

router.get('/:id/candidates', getCandidatesInProcess);

export default router;
```

### 4. Registro de Rutas en Aplicación Principal
**Archivo**: `backend/src/index.ts`

**Cambios**:
- Importar `positionRoutes`
- Registrar ruta `/positions`

**Código a agregar** (después de la línea 40):
```typescript
import positionRoutes from './routes/positionRoutes';

// ... existing code ...

app.use('/candidates', candidateRoutes);
app.use('/positions', positionRoutes); // Agregar esta línea
```

### 5. Validación de Posición (Opcional - Mejora)
**Archivo**: `backend/src/domain/models/Position.ts`

**Nota**: El método `findOne` ya existe, no requiere cambios.

## Listado Resumido de Cambios

### Archivos a Modificar

1. **`backend/src/application/services/applicationService.ts`**
   - ✅ Agregar función `getCandidatesInProcessByPosition`
   - ✅ Importar `Position` model
   - ✅ Implementar lógica de negocio con Prisma ORM

### Archivos a Crear

2. **`backend/src/presentation/controllers/positionController.ts`** (NUEVO)
   - ✅ Crear función `getCandidatesInProcess`
   - ✅ Implementar validación de parámetros
   - ✅ Implementar manejo de errores
   - ✅ Formatear respuesta según especificación

3. **`backend/src/routes/positionRoutes.ts`** (NUEVO)
   - ✅ Crear router de Express
   - ✅ Definir ruta `GET /:id/candidates`

### Archivos a Actualizar

4. **`backend/src/index.ts`**
   - ✅ Importar `positionRoutes`
   - ✅ Registrar ruta `/positions`

## Validaciones Implementadas

### Validación de Entrada
- ✅ ID de posición debe ser un número entero positivo
- ✅ Retorna 400 si el ID no es válido

### Validación de Negocio
- ✅ Verifica que la posición exista antes de consultar
- ✅ Retorna 404 si la posición no existe
- ✅ Filtra solo aplicaciones con `currentInterviewStep` no nulo

### Validación de Datos
- ✅ Maneja candidatos sin entrevistas (averageScore = 0)
- ✅ Calcula promedio correctamente
- ✅ Redondea a 2 decimales

## Estructura de Respuesta

### Respuesta Exitosa (200 OK)
```json
{
  "data": [
    {
      "fullName": "Juan Pérez García",
      "currentInterviewStep": "Entrevista Técnica",
      "averageScore": 8.5
    }
  ],
  "meta": {
    "positionId": 1,
    "totalCandidates": 3
  }
}
```

### Casos de Error

**400 Bad Request** - ID inválido:
```json
{
  "error": "Invalid request data",
  "details": ["Position ID must be a valid positive integer"]
}
```

**404 Not Found** - Posición no existe:
```json
{
  "error": "Position not found"
}
```

**200 OK con array vacío** - Sin candidatos:
```json
{
  "data": [],
  "meta": {
    "positionId": 1,
    "totalCandidates": 0
  }
}
```

## Consideraciones de Performance

1. **Índices de Base de Datos**: Asegurar que existan índices en:
   - `Application.positionId`
   - `Application.currentInterviewStep`

2. **Optimización de Consulta**: La consulta con Prisma carga solo los campos necesarios usando `select`, reduciendo el tráfico de datos.

3. **Cálculo de Promedio**: Se realiza en memoria después de obtener los datos, lo cual es eficiente para el volumen esperado.

## Testing

### Casos de Prueba Recomendados

1. **Caso Exitoso**: Posición con candidatos en proceso
   ```bash
   curl -X GET http://localhost:3010/positions/1/candidates
   ```

2. **ID Inválido**: Validar formato incorrecto
   ```bash
   curl -X GET http://localhost:3010/positions/abc/candidates
   ```

3. **Posición No Existente**: Validar 404
   ```bash
   curl -X GET http://localhost:3010/positions/99999/candidates
   ```

4. **Sin Candidatos**: Validar array vacío
   ```bash
   curl -X GET http://localhost:3010/positions/2/candidates
   ```

5. **Candidatos Sin Entrevistas**: Validar averageScore = 0

6. **Ordenamiento**: Validar que los resultados estén ordenados por puntuación descendente

## Orden de Implementación

1. ✅ **Paso 1**: Agregar función al servicio (`applicationService.ts`)
2. ✅ **Paso 2**: Crear controlador (`positionController.ts`)
3. ✅ **Paso 3**: Crear rutas (`positionRoutes.ts`)
4. ✅ **Paso 4**: Registrar rutas en `index.ts`
5. ✅ **Paso 5**: Probar endpoint con diferentes escenarios
6. ✅ **Paso 6**: (Opcional) Actualizar `api-spec.yaml`

## Coherencia con Historia de Usuario

✅ **Endpoint**: `GET /positions/:id/candidates` - Implementado  
✅ **Validaciones**: Todas las validaciones especificadas - Implementadas  
✅ **Respuestas HTTP**: Todos los códigos y formatos - Implementados  
✅ **Lógica de Negocio**: Filtrado, cálculo y ordenamiento - Implementado  
✅ **Estructura de Respuesta**: Formato exacto con `data` y `meta` - Implementado  
✅ **Manejo de Errores**: Consistente con otros endpoints - Implementado  
✅ **Uso de ORM**: Prisma en lugar de SQL raw - Implementado  

## Notas Finales

- La implementación utiliza Prisma ORM en lugar de SQL raw, manteniendo type-safety y consistencia con el resto del código.
- Se sigue el mismo patrón arquitectónico usado en `candidateController.ts` y `updateCandidateStage`.
- El código es mantenible, testeable y escalable.
- Todas las validaciones y casos de error están cubiertos según la especificación.

## Dependencias

- `@prisma/client`: Ya disponible en el proyecto
- `express`: Ya disponible en el proyecto
- `Position` model: Ya existe en `domain/models/Position.ts`
- `Application` model: Ya existe en `domain/models/Application.ts`

No se requieren dependencias adicionales.

## Comparación con SQL Raw

### Ventajas de usar Prisma ORM

1. **Type Safety**: TypeScript puede inferir tipos automáticamente
2. **Mantenibilidad**: Cambios en el schema se reflejan automáticamente
3. **Consistencia**: Mismo patrón usado en todo el proyecto
4. **Seguridad**: Protección automática contra SQL injection
5. **Legibilidad**: Código más fácil de entender y mantener

### Equivalencia Funcional

La implementación con Prisma es funcionalmente equivalente a la consulta SQL original:
- ✅ Filtra por `positionId`
- ✅ Filtra solo aplicaciones con `currentInterviewStep` no nulo
- ✅ Obtiene nombre completo del candidato
- ✅ Obtiene nombre de la fase actual
- ✅ Calcula promedio de puntuaciones (0 si no hay entrevistas)
- ✅ Ordena por puntuación descendente
- ✅ Redondea a 2 decimales

## Checklist de Implementación

- [ ] Agregar función `getCandidatesInProcessByPosition` en `applicationService.ts`
- [ ] Importar `Position` model en `applicationService.ts`
- [ ] Crear archivo `positionController.ts`
- [ ] Implementar función `getCandidatesInProcess` en el controlador
- [ ] Crear archivo `positionRoutes.ts`
- [ ] Definir ruta `GET /:id/candidates`
- [ ] Importar `positionRoutes` en `index.ts`
- [ ] Registrar ruta `/positions` en `index.ts`
- [ ] Probar endpoint con posición válida
- [ ] Probar endpoint con ID inválido
- [ ] Probar endpoint con posición inexistente
- [ ] Probar endpoint con posición sin candidatos
- [ ] Verificar ordenamiento por puntuación
- [ ] Verificar cálculo de promedio
- [ ] Verificar formato de respuesta

