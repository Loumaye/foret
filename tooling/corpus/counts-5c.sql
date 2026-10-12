-- Comptages 5C : ceux de 5B (counts.sql) + objets de règles. Contrôle d'idempotence et de non-modification du corpus 5B.
\pset tuples_only on
\pset format unaligned
SELECT value
FROM (
  SELECT 1 AS ord, 'ref.territory=' || count(*) AS value FROM ref.territory
  UNION ALL SELECT 2, 'ref.territory_relation=' || count(*) FROM ref.territory_relation
  UNION ALL SELECT 3, 'core.attachment=' || count(*) FROM core.attachment
  UNION ALL SELECT 4, 'corpus.source_document=' || count(*) FROM corpus.source_document
  UNION ALL SELECT 5, 'corpus.document_territory=' || count(*) FROM corpus.document_territory
  UNION ALL SELECT 6, 'corpus.document_link=' || count(*) FROM corpus.document_link
  UNION ALL SELECT 7, 'corpus.citation=' || count(*) FROM corpus.citation
  UNION ALL SELECT 8, 'corpus.reviewer_grant=' || count(*) FROM corpus.reviewer_grant
  UNION ALL SELECT 9, 'corpus.variable=' || count(*) FROM corpus.variable
  UNION ALL SELECT 10, 'corpus.rule=' || count(*) FROM corpus.rule
  UNION ALL SELECT 11, 'corpus.rule_version=' || count(*) FROM corpus.rule_version
  UNION ALL SELECT 12, 'corpus.rule_territory=' || count(*) FROM corpus.rule_territory
  UNION ALL SELECT 13, 'corpus.rule_parameter=' || count(*) FROM corpus.rule_parameter
  UNION ALL SELECT 14, 'corpus.rule_citation=' || count(*) FROM corpus.rule_citation
  UNION ALL SELECT 15, 'corpus.rule_relation=' || count(*) FROM corpus.rule_relation
  UNION ALL SELECT 16, 'corpus.review_event=' || count(*) FROM corpus.review_event
) counts
ORDER BY ord;