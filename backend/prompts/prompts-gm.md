# Para endpoint PUT /candidates/:id/stage

- prompt 1:
Sos un experto en base de datos. 
Dame una documentacion del modelo de datos que explique campos, relaciones y un diagrama en formato mermaid @schema.prisma

prompt 2:
Sos un experto en producto.
Dada esta historia de usuario:
"Crear un endpoint, PUT /candidates/:id/stage.
Este endpoint actualizará la etapa del candidato movido. Permite modificar la fase actual del proceso de entrevista en la que se encuentra un candidato específico."
Le falta detalle tecnico y especifico para permitir al developer completarla.
Proporciona una historia mejorada que sea mas clara, especifica y concisa acorde a las mejores precticas de producto.
Incluye descripcion completa de la funcionalidad. 
Lista exhaustiva de campos a tocar, estructura y URL.
Archivos a modificar acorde a la arquitectura y buenas practicas.
Pasos para que la tarea se asuma como completada.
Devuelve en formato markdown.

- prompt 3:
Sos un experto desarrollador de software full stack, dada la siguiente historia de usuario @user_history_update_stage_candidate.md
Tu tarea es definir e implementar una estrategia para llevar a cabo la historia de usuario.
La estrategia debe mantener coherencia con lo establecido en la historia de usuario.
Genera la documentacion.
Reraliza un listado resumido de cambios aplicados.

- prompt 4:
Sos un experto desarrollador de software full stack.
Dada esta historia de usuario @user_history_update_stage_candidate genera por medio de curl pruebas SOLO para las "funcionalidades basicas" dentro de los "criterios de aceptacion".

# Para endpoint GET /positions/:id/candidates

- prompt 5:
Sos un experto analista de base de datos. 
Necesito una consulta en Postgresql acorde al modelo de datos @schema.prisma que me permita:
"obtener todos los candidatos en proceso para una determinada posición, es decir, todas las aplicaciones para un determinado positionID." 
Debe proporcionar la siguiente información básica:
Nombre completo del candidato (de la tabla candidate).
current_interview_step: en qué fase del proceso está el candidato (de la tabla application).
La puntuación media del candidato. Recuerda que cada entrevista (interview) realizada por el candidato tiene un score
Genera un documento en formato markdwon.

- prompt 6:
Sos un experto en producto.
Dada esta historia de usuario:
"Crear un endpoint, GET /positions/:id/candidates
Este endpoint recogerá todos los candidatos en proceso para una determinada posición, es decir, todas las aplicaciones para un determinado positionID. 
Debe proporcionar la siguiente información básica:
Nombre completo del candidato (de la tabla candidate).
current_interview_step: en qué fase del proceso está el candidato (de la tabla application).
La puntuación media del candidato. Recuerda que cada entrevista (interview) realizada por el candidato tiene un score"
La query sql a usar es @query_get_candidates_in_process_for_a_position.md 
Proporciona una historia mejorada que sea mas clara, especifica y concisa acorde a las mejores precticas de producto.
Incluye descripcion completa de la funcionalidad. 
Lista exhaustiva de campos a tocar, estructura y URL.
Archivos a modificar acorde a la arquitectura y buenas practicas.
Pasos para que la tarea se asuma como completada.
Devuelve en formato markdown.

- prompt 7:
Sos un experto desarrollador de software full stack, dada la siguiente historia de usuario @user_history_get_candidates_in_process_for_a_position.md
Tu tarea es definir una estrategia para implementar la historia de usuario.
La estrategia debe mantener coherencia con lo establecido en la historia de usuario.
No uses la query como sql puro, usala segun el ORM. 
Reraliza un listado resumido de cambios aplicados.
Genera la documentacion en formato markdown.

- prompt 8:
Sos un experto desarrollador de software full stack.
Dada esta historia de usuario @user_history_get_candidates_in_process_for_a_position.md genera por medio de curl SOLO los testing de prueba recomendados.