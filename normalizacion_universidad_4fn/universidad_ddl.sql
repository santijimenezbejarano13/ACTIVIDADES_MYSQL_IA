-- =============================================================================
-- Proyecto  : Normalización hasta 4FN de la tabla monolítica `Universidad`
-- Motor     : MySQL 8.x (compatible con MySQL 5.7 salvo CHECK explícito)
-- Archivo   : universidad_ddl.sql
-- Uso       : mysql -u root -p < universidad_ddl.sql
-- =============================================================================

DROP DATABASE IF EXISTS universidad;
CREATE DATABASE universidad
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE universidad;

-- =============================================================================
-- 3FN: `Departamento` pasa a su propia tabla para que el nombre del
-- departamento se almacene una sola vez (elimina la dependencia transitiva
-- y la repetición de texto detectada en la tabla original).
-- =============================================================================
CREATE TABLE Departamento (
    DepartamentoID    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    NombreDepartamento VARCHAR(100) NOT NULL,
    PRIMARY KEY (DepartamentoID),
    UNIQUE KEY uq_departamento_nombre (NombreDepartamento)
) ENGINE = InnoDB;

-- =============================================================================
-- 2FN: entidades independientes, cada una con su clave primaria simple.
-- Ningún nombre (curso, profesor, departamento) se repite entre filas.
-- =============================================================================
CREATE TABLE Estudiante (
    EstudianteID     INT UNSIGNED NOT NULL AUTO_INCREMENT,
    NombreEstudiante VARCHAR(100) NOT NULL,
    PRIMARY KEY (EstudianteID)
) ENGINE = InnoDB;

CREATE TABLE Profesor (
    ProfesorID     INT UNSIGNED NOT NULL AUTO_INCREMENT,
    NombreProfesor VARCHAR(100) NOT NULL,
    PRIMARY KEY (ProfesorID),
    UNIQUE KEY uq_profesor_nombre (NombreProfesor)
) ENGINE = InnoDB;

CREATE TABLE Curso (
    CursoID        INT UNSIGNED NOT NULL AUTO_INCREMENT,
    NombreCurso    VARCHAR(100) NOT NULL,
    DepartamentoID INT UNSIGNED NOT NULL,
    PRIMARY KEY (CursoID),
    UNIQUE KEY uq_curso_nombre (NombreCurso),
    CONSTRAINT fk_curso_departamento
        FOREIGN KEY (DepartamentoID) REFERENCES Departamento (DepartamentoID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE = InnoDB;

-- =============================================================================
-- 4FN: las dependencias multivaluadas independientes se separan en dos
-- relaciones binarias.
--   - `Inscripcion`     : qué cursos cursa cada estudiante.
--   - `CursoProfesor`   : qué profesores dictan cada curso.
-- Ambas usan clave primaria compuesta que además actúa como clave foránea
-- compuesta hacia sus tablas padre.
-- =============================================================================
CREATE TABLE Inscripcion (
    EstudianteID INT UNSIGNED NOT NULL,
    CursoID      INT UNSIGNED NOT NULL,
    PRIMARY KEY (EstudianteID, CursoID),
    CONSTRAINT fk_inscripcion_estudiante
        FOREIGN KEY (EstudianteID) REFERENCES Estudiante (EstudianteID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_inscripcion_curso
        FOREIGN KEY (CursoID) REFERENCES Curso (CursoID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE CursoProfesor (
    CursoID    INT UNSIGNED NOT NULL,
    ProfesorID INT UNSIGNED NOT NULL,
    PRIMARY KEY (CursoID, ProfesorID),
    KEY idx_cursoprofesor_profesor (ProfesorID),
    CONSTRAINT fk_cursoprofesor_curso
        FOREIGN KEY (CursoID) REFERENCES Curso (CursoID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_cursoprofesor_profesor
        FOREIGN KEY (ProfesorID) REFERENCES Profesor (ProfesorID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE = InnoDB;

-- =============================================================================
-- DATOS DE EJEMPLO (verificación).
-- La captura del enunciado no incluye filas INSERT; estos datos son
-- representativos y respetan las reglas de negocio confirmadas. Son
-- opcionales: pueden eliminarse sin afectar el modelo.
-- =============================================================================
INSERT INTO Departamento (NombreDepartamento) VALUES
    ('Sistemas'),
    ('Matematicas');

INSERT INTO Profesor (NombreProfesor) VALUES
    ('Ana Torres'),
    ('Luis Gomez'),
    ('Maria Ruiz');

INSERT INTO Estudiante (NombreEstudiante) VALUES
    ('Carla Diaz'),
    ('Juan Perez'),
    ('Sofia Lima');

INSERT INTO Curso (NombreCurso, DepartamentoID) VALUES
    ('Bases de Datos', 1),
    ('Calculo I',      2);

INSERT INTO Inscripcion (EstudianteID, CursoID) VALUES
    (1, 1),
    (2, 1),
    (1, 2),
    (3, 2);

INSERT INTO CursoProfesor (CursoID, ProfesorID) VALUES
    (1, 1),
    (1, 2),
    (2, 3),
    (2, 1);
