CREATE TABLE cours (
  code       TEXT PRIMARY KEY,
  titre      TEXT NOT NULL,
  enseignant TEXT
);
INSERT INTO cours VALUES
  ('420-3R4-VL', 'Administration des reseaux', 'Bob Gagnon'),
  ('420-2S4-VL', 'Securite informatique',      'Bob Gagnon'),
  ('420-4D5-VL', 'Conteneurs et DevOps',       'Bob Gagnon');
