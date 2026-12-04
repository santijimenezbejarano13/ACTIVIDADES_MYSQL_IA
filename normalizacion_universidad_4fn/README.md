# Normalización a 4FN de la tabla monolítica `Universidad`

Proyecto de base de datos relacional (MySQL) que normaliza la tabla `Universidad` del Ejercicio 1 hasta la **Cuarta Forma Normal (4FN)**, eliminando la redundancia de nombres de cursos, profesores y departamentos, y resolviendo las dependencias parciales, transitivas y multivaluadas.

## Contenido

| Archivo | Descripción |
|---|---|
| `universidad_ddl.sql` | DDL de MySQL: base de datos, 6 tablas, claves primarias, foráneas e integridad referencial. Incluye datos de ejemplo opcionales. |
| `diagrama_er.png` | Diagrama UML Entidad-Relación del modelo final (entidades, atributos, PK/FK y cardinalidades). |
| `README.md` | Este documento: justificación de cada forma normal. |

## Esquema original

```sql
CREATE TABLE Universidad (
    EstudianteID int,
    NombreEstudiante varchar(100),
    CursoID int,
    NombreCurso varchar(100),
    ProfesorID int,
    NombreProfesor varchar(100),
    Departamento varchar(100)
);
```

La captura del enunciado señala tres problemas en esta tabla: **redundancia** (los nombres de cursos, profesores y departamentos se repiten en cada fila), **dependencias parciales** (atributos que dependen solo de parte de la clave compuesta) y **dependencias transitivas** (campos que dependen de otros atributos no clave).

> **Nota de interpretación:** la captura adjunta no incluye filas `INSERT` de datos de ejemplo (solo el `CREATE TABLE` y los tres problemas señalados). Para verificar las dependencias funcionales se construyó un conjunto de datos representativo, coherente con las reglas de negocio confirmadas, que se incluye al final de `universidad_ddl.sql` y se usa como referencia en las justificaciones siguientes.

## Reglas de negocio confirmadas

1. Un estudiante puede tener varios profesores en un mismo curso.
2. Un curso puede tener más de un profesor asignado, y un profesor puede dictar varios cursos.
3. `Departamento` es un valor de texto que depende del curso, no del profesor, y puede repetirse entre cursos sin afectar la normalización.

## Clave primaria compuesta identificada

Con la regla 1, para un mismo par `(EstudianteID, CursoID)` pueden existir varias filas con distintos profesores. Ningún par de columnas distingue todas las filas: la única clave candidata es la ternaria:

```
PK(Universidad) = (EstudianteID, CursoID, ProfesorID)
```

Los datos de ejemplo lo confirman: el estudiante 1 (`Carla Diaz`) cursa `Bases de Datos` (curso 1), que es dictado por los profesores 1 y 2; las filas `(1, 1, 1)` y `(1, 1, 2)` solo se distinguen por `ProfesorID`.

## Dependencias funcionales identificadas (justificadas con las reglas y los datos)

| Dependencia | Tipo | Justificación |
|---|---|---|
| `EstudianteID → NombreEstudiante` | Parcial | El nombre del estudiante depende solo de `EstudianteID`, no de la clave completa; se repite en cada fila de cada curso que cursa. |
| `CursoID → NombreCurso` | Parcial | El nombre del curso depende solo de `CursoID`; se repite en cada fila de cada estudiante inscrito. |
| `ProfesorID → NombreProfesor` | Parcial | El nombre del profesor depende solo de `ProfesorID` (regla 2: puede dictar varios cursos); se repite en cada fila. |
| `CursoID → Departamento` | Parcial + Transitiva | Regla 3: el departamento depende del curso, no del profesor ni del estudiante. En la tabla original se alcanza a través de atributos no clave (`NombreCurso`), por lo que también constituye dependencia transitiva: PK → `NombreCurso` → `Departamento`. |
| `EstudianteID ↠ CursoID` y `CursoID ↠ ProfesorID` | Multivaluadas independientes (MVD) | Reglas 1 y 2: los cursos de un estudiante y los profesores de un curso son hechos independientes entre sí. En la tabla ternaria, si el estudiante 1 cursa el curso 1 y este tiene los profesores 1 y 2, los hechos "el estudiante 1 cursa el curso 1" y "el profesor 1 dicta el curso 1" se almacenan duplicados en las filas `(1,1,1)` y `(1,1,2)`. |

---

## Primera Forma Normal (1FN)

**Detectado:** la tabla original ya está en 1FN: todos sus atributos son atómicos (un solo valor por celda, sin grupos repetitivos ni columnas multivaluadas). Sin embargo, no declara clave primaria.

**Acción concreta:** se declara explícitamente la clave primaria compuesta `(EstudianteID, CursoID, ProfesorID)` identificada a partir de los datos y las reglas de negocio. No se elimina ninguna tabla.

## Segunda Forma Normal (2FN)

**Detectado:** con la clave ternaria, tres dependencias parciales violan la 2FN:

- `EstudianteID → NombreEstudiante`
- `CursoID → NombreCurso` y `CursoID → Departamento`
- `ProfesorID → NombreProfesor`

Cada nombre se repite en todas las filas donde aparece la misma entidad: por ejemplo, `Bases de Datos` se repite una vez por cada combinación estudiante-profesor del curso.

**Acción concreta:** se proyecta la tabla monolítica en relaciones donde cada atributo no clave dependa de la clave completa:

| Tabla nueva | Columnas | Dependencia que resuelve |
|---|---|---|
| `Estudiante` | `EstudianteID` (PK), `NombreEstudiante` | `EstudianteID → NombreEstudiante` |
| `Curso` | `CursoID` (PK), `NombreCurso`, `DepartamentoID` (FK) | `CursoID → NombreCurso, Departamento` |
| `Profesor` | `ProfesorID` (PK), `NombreProfesor` | `ProfesorID → NombreProfesor` |
| `Inscripcion` | `(EstudianteID, CursoID, ProfesorID)` PK compuesta | relación ternaria resultante, sin atributos dependientes parciales (se reestructura en la 4FN) |

## Tercera Forma Normal (3FN)

**Detectado:** en la tabla original, `Departamento` no depende directamente de la clave, sino a través de otro atributo no clave: PK → `NombreCurso` → `Departamento` (dependencia transitiva, señalada por el enunciado como "algunos campos dependen de otros atributos no clave"). Si `Departamento` se conservara como texto en `Curso`, el nombre del departamento se seguiría repitiendo en cada curso del mismo departamento.

**Acción concreta:** `Departamento` pasa a su propia tabla, como pide el enunciado:

| Tabla nueva | Columnas | Efecto |
|---|---|---|
| `Departamento` | `DepartamentoID` (PK), `NombreDepartamento` (UNIQUE) | El nombre de cada departamento se almacena **una sola vez**. |
| `Curso` (ajustada) | `CursoID` (PK), `NombreCurso` (UNIQUE), `DepartamentoID` (FK → `Departamento`) | La dependencia se vuelve directa: `CursoID → DepartamentoID`. Un curso referencia al departamento; el texto ya no se repite entre cursos. |

Las tablas `Estudiante`, `Profesor` e `Inscripcion` no tienen dependencias transitivas y quedan sin cambios estructurales. Los nombres (`NombreCurso`, `NombreProfesor`, `NombreDepartamento`) llevan restricción `UNIQUE` para garantizar que no se repitan.

## Cuarta Forma Normal (4FN)

**Detectado:** tras la 3FN quedaría la relación ternaria `Inscripcion(EstudianteID, CursoID, ProfesorID)` con dos dependencias multivaluadas **independientes**:

- `EstudianteID ↠ CursoID` (los cursos que cursa un estudiante no dependen de los profesores)
- `CursoID ↠ ProfesorID` (los profesores de un curso no dependen de los estudiantes)

Como no hay dependencia entre ambas, la tabla ternaria fuerza a repetir cada combinación: si el curso 1 tiene 2 profesores y 30 estudiantes, el hecho "profesor 1 dicta el curso 1" se almacena 30 veces, y el hecho "estudiante X cursa el curso 1" se almacena 2 veces por cada profesor. Esto viola la 4FN (MVD no triviales sobre una clave con atributos no triviales independientes) y reintroduce redundancia.

**Acción concreta:** la relación ternaria se descompone en sus dos relaciones binarias independientes (regla de descomposición en 4FN: R(A,B,C) con A ↠ B y A ↠ C se divide en R1(A,B) y R2(A,C)):

| Tabla nueva | Columnas | MVD que resuelve |
|---|---|---|
| `Inscripcion` (redefinida) | `(EstudianteID, CursoID)` PK compuesta, ambas FK | `EstudianteID ↠ CursoID` |
| `CursoProfesor` | `(CursoID, ProfesorID)` PK compuesta, ambas FK | `CursoID ↠ ProfesorID` |

Con esto, "un estudiante puede tener varios profesores en un mismo curso" (regla 1) se cumple de forma derivada: el estudiante está inscrito en el curso (`Inscripcion`) y ese curso tiene varios profesores (`CursoProfesor`), sin duplicar ninguna de las dos afirmaciones.

---

## Modelo final (4FN): 6 tablas

![Diagrama Entidad-Relación](diagrama_er.png)

```mermaid
erDiagram
    ESTUDIANTE ||--o{ INSCRIPCION : "se inscribe"
    CURSO ||--o{ INSCRIPCION : "recibe"
    CURSO ||--o{ CURSO_PROFESOR : "es dictado en"
    PROFESOR ||--o{ CURSO_PROFESOR : "dicta"
    DEPARTAMENTO ||--o{ CURSO : "agrupa"

    ESTUDIANTE {
        int EstudianteID PK
        varchar NombreEstudiante
    }
    INSCRIPCION {
        int EstudianteID PK, FK
        int CursoID PK, FK
    }
    CURSO {
        int CursoID PK
        varchar NombreCurso
        int DepartamentoID FK
    }
    CURSO_PROFESOR {
        int CursoID PK, FK
        int ProfesorID PK, FK
    }
    PROFESOR {
        int ProfesorID PK
        varchar NombreProfesor
    }
    DEPARTAMENTO {
        int DepartamentoID PK
        varchar NombreDepartamento
    }
```

**Cardinalidades:**

- `Estudiante` 1 — N `Inscripcion` N — 1 `Curso`: un estudiante se inscribe en varios cursos y un curso tiene varios estudiantes.
- `Curso` 1 — N `CursoProfesor` N — 1 `Profesor`: un curso dicta varios profesores y un profesor dicta varios cursos (regla 2).
- `Departamento` 1 — N `Curso`: varios cursos pueden pertenecer al mismo departamento (regla 3, el valor puede repetirse entre cursos sin duplicar el texto).

## Cómo ejecutar

```bash
mysql -u root -p < universidad_ddl.sql
```

El script crea la base `universidad`, las 6 tablas con sus claves y restricciones, y carga datos de ejemplo opcionales (pueden borrarse del archivo si solo se requiere el DDL).

## Verificación de integridad incluida en el DDL

- Claves primarias simples en `Estudiante`, `Curso`, `Profesor` y `Departamento`; compuestas en `Inscripcion` y `CursoProfesor` (que además actúan como FK compuestas hacia las tablas padre).
- `UNIQUE` en `NombreCurso`, `NombreProfesor` y `NombreDepartamento`: ningún nombre se almacena más de una vez.
- FK con `ON UPDATE CASCADE` y `ON DELETE RESTRICT`: no se permiten inscripciones ni asignaciones hacia estudiantes, cursos o profesores inexistentes, ni borrar un registro padre del que dependan filas.
- Motor InnoDB y `utf8mb4`, que exige MySQL para hacer efectivas las claves foráneas.
