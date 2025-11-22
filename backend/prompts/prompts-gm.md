prompt 1:
Sos un experto en base de datos. Dame una documentacion del modelo de datos que explique campos, relaciones y un diagrama en formato mermaid @schema.prisma

prompt 2:
Sos un experto en producto.
Dada esta historia de usuario
"Crear un endpoint, PUT /candidates/:id/stage.
Este endpoint actualizará la etapa del candidato movido. Permite modificar la fase actual del proceso de entrevista en la que se encuentra un candidato específico."
Le falta detalle tecnico y especifico para permitir al developer completarla.
Proporciona una historia mejorada que sea mas clara, especifica y concisa acorde a las mejores precticas de producto.
Incluye descripcion completa de la funcionalidad. 
Lista exhaustiva de campos a tocar, estructura y URL.
Archivos a modificar acorde a la arquitectura y buenas practicas.
Pasos para que la tarea se asuma como completada.
Devuelve en formato markdown.

prompt 3:
Sos un experto desarrollador de software full stack, dada la siguiente historia de usuario @user_history_update_stage_candidate.md
Tu tarea es definir e implementar una estrategia para llevar a cabo la historia de usuario.
La estrategia debe mantener coherencia con lo establecido en la historia de usuario.
Genera la documentacion.
Reraliza un listado resumido de cambios aplicados.

prompt 4:
Sos un experto desarrollador de software full stack.
Dada esta historia de usuario @user_history_update_stage_candidate genera por medio de curl pruebas SOLO para las "funcionalidades basicas" dentro de los "criterios de aceptacion".