# Consulta SQL: Candidatos en Proceso por Posición

## Descripción
Esta consulta obtiene todos los candidatos que están en proceso de selección para una posición determinada, incluyendo su nombre completo, la fase actual del proceso y su puntuación media.

## Consulta SQL

```sql
 
```

## Explicación de la Consulta

### Tablas Involucradas
- **Application**: Tabla principal que contiene las aplicaciones de candidatos a posiciones
- **Candidate**: Información del candidato (nombre, email, etc.)
- **InterviewStep**: Información de la fase actual del proceso de entrevistas
- **Interview**: Entrevistas realizadas con sus puntuaciones

### JOINs Utilizados
1. **INNER JOIN con Candidate**: Obtiene la información del candidato
2. **INNER JOIN con InterviewStep**: Obtiene el nombre de la fase actual
3. **LEFT JOIN con Interview**: Obtiene las entrevistas realizadas (LEFT porque puede que no haya entrevistas aún)

### Campos Retornados
- `nombre_completo`: Nombre completo del candidato (firstName + lastName)
- `current_interview_step`: Nombre de la fase actual del proceso de entrevistas
- `puntuacion_media`: Promedio de las puntuaciones de las entrevistas (0 si no hay entrevistas)

### Parámetros
- `:positionId`: ID de la posición para la cual se desean obtener los candidatos en proceso

### Ordenamiento
Los resultados se ordenan por puntuación media de mayor a menor.

## Ejemplo de Uso

```sql
-- Obtener candidatos en proceso para la posición con ID = 1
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
    a."positionId" = 1
GROUP BY 
    c.id,
    c."firstName",
    c."lastName",
    istep.name
ORDER BY 
    puntuacion_media DESC;
```

## Notas Importantes

1. **Nombres de Tablas**: En PostgreSQL, cuando las tablas tienen nombres con mayúsculas (como en Prisma), deben ir entre comillas dobles.

2. **Puntuación Media**: Se utiliza `COALESCE(AVG(i.score), 0)` para que los candidatos sin entrevistas muestren 0 en lugar de NULL.

3. **LEFT JOIN**: Se usa LEFT JOIN con Interview porque un candidato puede estar en proceso pero aún no haber tenido entrevistas.

4. **GROUP BY**: Es necesario agrupar por todos los campos no agregados debido a las reglas de SQL para funciones de agregación (AVG en este caso).

