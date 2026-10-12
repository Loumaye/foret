\pset tuples_only on
\pset format unaligned
SELECT 'ref.territory=' || count(*) FROM ref.territory UNION ALL
SELECT 'ref.territory_relation=' || count(*) FROM ref.territory_relation UNION ALL
SELECT 'core.attachment=' || count(*) FROM core.attachment UNION ALL
SELECT 'corpus.source_document=' || count(*) FROM corpus.source_document UNION ALL
SELECT 'corpus.document_territory=' || count(*) FROM corpus.document_territory UNION ALL
SELECT 'corpus.document_link=' || count(*) FROM corpus.document_link UNION ALL
SELECT 'corpus.citation=' || count(*) FROM corpus.citation UNION ALL
SELECT 'corpus.reviewer_grant=' || count(*) FROM corpus.reviewer_grant;
