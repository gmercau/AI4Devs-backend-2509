# Documentación del Modelo de Datos

## Resumen General

Este documento describe el modelo de datos del sistema de gestión de reclutamiento. El sistema permite gestionar candidatos, empresas, posiciones de trabajo, aplicaciones y procesos de entrevistas.

---

## Entidades y Campos

### 1. Candidate (Candidato)

Entidad principal que representa a los candidatos que aplican a posiciones de trabajo.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `firstName` | String(100) | Nombre del candidato | Requerido |
| `lastName` | String(100) | Apellido del candidato | Requerido |
| `email` | String(255) | Correo electrónico | Requerido, Único |
| `phone` | String(15) | Número de teléfono | Opcional |
| `address` | String(100) | Dirección de residencia | Opcional |

**Relaciones:**
- Uno a muchos con `Education`
- Uno a muchos con `WorkExperience`
- Uno a muchos con `Resume`
- Uno a muchos con `Application`

---

### 2. Education (Educación)

Representa la formación académica de los candidatos.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `institution` | String(100) | Nombre de la institución educativa | Requerido |
| `title` | String(250) | Título obtenido | Requerido |
| `startDate` | DateTime | Fecha de inicio de estudios | Requerido |
| `endDate` | DateTime | Fecha de finalización de estudios | Opcional |
| `candidateId` | Int | ID del candidato | FK → Candidate |

**Relaciones:**
- Muchos a uno con `Candidate`

---

### 3. WorkExperience (Experiencia Laboral)

Representa la experiencia laboral previa de los candidatos.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `company` | String(100) | Nombre de la empresa | Requerido |
| `position` | String(100) | Cargo ocupado | Requerido |
| `description` | String(200) | Descripción del trabajo realizado | Opcional |
| `startDate` | DateTime | Fecha de inicio | Requerido |
| `endDate` | DateTime | Fecha de finalización | Opcional |
| `candidateId` | Int | ID del candidato | FK → Candidate |

**Relaciones:**
- Muchos a uno con `Candidate`

---

### 4. Resume (Currículum)

Representa los archivos de currículum subidos por los candidatos.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `filePath` | String(500) | Ruta del archivo en el servidor | Requerido |
| `fileType` | String(50) | Tipo de archivo (PDF, DOC, etc.) | Requerido |
| `uploadDate` | DateTime | Fecha y hora de subida | Requerido |
| `candidateId` | Int | ID del candidato | FK → Candidate |

**Relaciones:**
- Muchos a uno con `Candidate`

---

### 5. Company (Empresa)

Representa las empresas que publican posiciones de trabajo.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `name` | String | Nombre de la empresa | Requerido, Único |

**Relaciones:**
- Uno a muchos con `Employee`
- Uno a muchos con `Position`

---

### 6. Employee (Empleado)

Representa a los empleados de las empresas que actúan como reclutadores o entrevistadores.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `companyId` | Int | ID de la empresa | FK → Company |
| `name` | String | Nombre del empleado | Requerido |
| `email` | String | Correo electrónico | Requerido, Único |
| `role` | String | Rol del empleado | Requerido |
| `isActive` | Boolean | Indica si el empleado está activo | Default: true |

**Relaciones:**
- Muchos a uno con `Company`
- Uno a muchos con `Interview`

---

### 7. InterviewType (Tipo de Entrevista)

Define los diferentes tipos de entrevistas (técnica, HR, cultural, etc.).

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `name` | String | Nombre del tipo de entrevista | Requerido |
| `description` | String | Descripción del tipo | Opcional |

**Relaciones:**
- Uno a muchos con `InterviewStep`

---

### 8. InterviewFlow (Flujo de Entrevista)

Define los flujos de entrevista que pueden ser aplicados a diferentes posiciones.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `description` | String | Descripción del flujo | Opcional |

**Relaciones:**
- Uno a muchos con `InterviewStep`
- Uno a muchos con `Position`

---

### 9. InterviewStep (Paso de Entrevista)

Representa los pasos individuales dentro de un flujo de entrevista.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `interviewFlowId` | Int | ID del flujo de entrevista | FK → InterviewFlow |
| `interviewTypeId` | Int | ID del tipo de entrevista | FK → InterviewType |
| `name` | String | Nombre del paso | Requerido |
| `orderIndex` | Int | Orden del paso en el flujo | Requerido |

**Relaciones:**
- Muchos a uno con `InterviewFlow`
- Muchos a uno con `InterviewType`
- Uno a muchos con `Application`
- Uno a muchos con `Interview`

---

### 10. Position (Posición)

Representa las posiciones de trabajo publicadas por las empresas.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `companyId` | Int | ID de la empresa | FK → Company |
| `interviewFlowId` | Int | ID del flujo de entrevista | FK → InterviewFlow |
| `title` | String | Título del puesto | Requerido |
| `description` | String | Descripción breve | Requerido |
| `status` | String | Estado de la posición | Default: "Draft" |
| `isVisible` | Boolean | Si es visible públicamente | Default: false |
| `location` | String | Ubicación del trabajo | Requerido |
| `jobDescription` | String | Descripción detallada del trabajo | Requerido |
| `requirements` | String | Requisitos para el puesto | Opcional |
| `responsibilities` | String | Responsabilidades del puesto | Opcional |
| `salaryMin` | Float | Salario mínimo | Opcional |
| `salaryMax` | Float | Salario máximo | Opcional |
| `employmentType` | String | Tipo de empleo (Full-time, Part-time, etc.) | Opcional |
| `benefits` | String | Beneficios ofrecidos | Opcional |
| `companyDescription` | String | Descripción de la empresa | Opcional |
| `applicationDeadline` | DateTime | Fecha límite para aplicar | Opcional |
| `contactInfo` | String | Información de contacto | Opcional |

**Relaciones:**
- Muchos a uno con `Company`
- Muchos a uno con `InterviewFlow`
- Uno a muchos con `Application`

---

### 11. Application (Aplicación)

Representa las aplicaciones de candidatos a posiciones específicas.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `positionId` | Int | ID de la posición | FK → Position |
| `candidateId` | Int | ID del candidato | FK → Candidate |
| `applicationDate` | DateTime | Fecha de aplicación | Requerido |
| `currentInterviewStep` | Int | Paso actual en el flujo de entrevista | FK → InterviewStep |
| `notes` | String | Notas adicionales | Opcional |

**Relaciones:**
- Muchos a uno con `Position`
- Muchos a uno con `Candidate`
- Muchos a uno con `InterviewStep`
- Uno a muchos con `Interview`

---

### 12. Interview (Entrevista)

Representa las entrevistas individuales realizadas durante el proceso de selección.

| Campo | Tipo | Descripción | Restricciones |
|-------|------|-------------|---------------|
| `id` | Int | Identificador único | PK, Auto-incremento |
| `applicationId` | Int | ID de la aplicación | FK → Application |
| `interviewStepId` | Int | ID del paso de entrevista | FK → InterviewStep |
| `employeeId` | Int | ID del entrevistador | FK → Employee |
| `interviewDate` | DateTime | Fecha y hora de la entrevista | Requerido |
| `result` | String | Resultado de la entrevista | Opcional |
| `score` | Int | Puntuación obtenida | Opcional |
| `notes` | String | Notas de la entrevista | Opcional |

**Relaciones:**
- Muchos a uno con `Application`
- Muchos a uno con `InterviewStep`
- Muchos a uno con `Employee`

---

## Diagrama de Entidad-Relación

```mermaid
erDiagram
    Candidate ||--o{ Education : "tiene"
    Candidate ||--o{ WorkExperience : "tiene"
    Candidate ||--o{ Resume : "tiene"
    Candidate ||--o{ Application : "aplica"
    
    Company ||--o{ Employee : "emplea"
    Company ||--o{ Position : "publica"
    
    InterviewFlow ||--o{ InterviewStep : "contiene"
    InterviewFlow ||--o{ Position : "define"
    
    InterviewType ||--o{ InterviewStep : "clasifica"
    
    InterviewStep ||--o{ Application : "tiene"
    InterviewStep ||--o{ Interview : "incluye"
    
    Position ||--o{ Application : "recibe"
    
    Application ||--o{ Interview : "genera"
    
    Employee ||--o{ Interview : "realiza"
    
    Candidate {
        int id PK
        string firstName
        string lastName
        string email UK
        string phone
        string address
    }
    
    Education {
        int id PK
        string institution
        string title
        datetime startDate
        datetime endDate
        int candidateId FK
    }
    
    WorkExperience {
        int id PK
        string company
        string position
        string description
        datetime startDate
        datetime endDate
        int candidateId FK
    }
    
    Resume {
        int id PK
        string filePath
        string fileType
        datetime uploadDate
        int candidateId FK
    }
    
    Company {
        int id PK
        string name UK
    }
    
    Employee {
        int id PK
        int companyId FK
        string name
        string email UK
        string role
        boolean isActive
    }
    
    InterviewType {
        int id PK
        string name
        string description
    }
    
    InterviewFlow {
        int id PK
        string description
    }
    
    InterviewStep {
        int id PK
        int interviewFlowId FK
        int interviewTypeId FK
        string name
        int orderIndex
    }
    
    Position {
        int id PK
        int companyId FK
        int interviewFlowId FK
        string title
        string description
        string status
        boolean isVisible
        string location
        string jobDescription
        string requirements
        string responsibilities
        float salaryMin
        float salaryMax
        string employmentType
        string benefits
        string companyDescription
        datetime applicationDeadline
        string contactInfo
    }
    
    Application {
        int id PK
        int positionId FK
        int candidateId FK
        datetime applicationDate
        int currentInterviewStep FK
        string notes
    }
    
    Interview {
        int id PK
        int applicationId FK
        int interviewStepId FK
        int employeeId FK
        datetime interviewDate
        string result
        int score
        string notes
    }
```

---

## Flujo del Proceso de Reclutamiento

1. **Registro de Candidato**: Un candidato se registra en el sistema proporcionando información personal, educación, experiencia laboral y subiendo su currículum.

2. **Creación de Posición**: Una empresa crea una posición de trabajo y la asocia con un flujo de entrevista específico.

3. **Aplicación**: Un candidato aplica a una posición, creando un registro de `Application` que se asocia con el primer paso del flujo de entrevista.

4. **Proceso de Entrevista**: Los empleados de la empresa realizan entrevistas según los pasos definidos en el flujo. Cada entrevista se registra con su resultado y puntuación.

5. **Seguimiento**: La aplicación avanza a través de los diferentes pasos del flujo de entrevista hasta completar el proceso o ser rechazada.

---

## Notas de Diseño

- **Integridad Referencial**: Todas las relaciones están definidas con claves foráneas que garantizan la integridad de los datos.

- **Unicidad**: Los campos de email en `Candidate` y `Employee` son únicos, así como el nombre en `Company`.

- **Flexibilidad**: El sistema permite definir flujos de entrevista personalizados para diferentes posiciones mediante `InterviewFlow` y `InterviewStep`.

- **Historial**: Cada entrevista se registra individualmente, permitiendo mantener un historial completo del proceso.

- **Estado**: El campo `currentInterviewStep` en `Application` permite rastrear en qué paso del proceso se encuentra cada aplicación.

---

## Convenciones

- **PK**: Primary Key (Clave Primaria)
- **FK**: Foreign Key (Clave Foránea)
- **UK**: Unique Key (Clave Única)
- Los campos opcionales se marcan con `?` en el schema de Prisma
- Los valores por defecto se indican con `@default()` en el schema

