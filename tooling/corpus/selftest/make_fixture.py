#!/usr/bin/env python3
"""Jeu d'essai SYNTHÉTIQUE pour l'auto-contrôle de la chaîne 5B (aucune donnée réelle).

Crée dans <dir> :
  remote/   fichiers « publiés » (CSV façon COG, PDF minimaux écrits à la main) servis par des URL file:// ;
  lots/     manifestes syn-cog, syn-ser, syn-srgs (is_synthetic = true) ;
  lock.json empreintes de tous les fichiers sauf la liste des communes (pour tester l'épinglage au 1er téléchargement).
"""
from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path


def pdf(pages: list[list[str]]) -> bytes:
    """PDF 1.4 minimal, texte Helvetica en WinAnsi, une page par liste de lignes."""
    objs: list[bytes] = []
    n = len(pages)
    kids = ' '.join(f'{3 + 2 * i} 0 R' for i in range(n))
    objs.append(b'<< /Type /Catalog /Pages 2 0 R >>')
    objs.append(f'<< /Type /Pages /Kids [{kids}] /Count {n} >>'.encode())
    font_id = 3 + 2 * n
    for i, lines in enumerate(pages):
        content = 'BT /F1 11 Tf 50 780 Td 14 TL\n' + '\n'.join(
            '(' + l.replace('\\', '\\\\').replace('(', '\\(').replace(')', '\\)') + ") '" for l in lines) + '\nET'
        data = content.encode('cp1252')
        objs.append(f'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 {font_id} 0 R >> >> /Contents {4 + 2 * i} 0 R >>'.encode())
        objs.append(b'<< /Length ' + str(len(data)).encode() + b' >>\nstream\n' + data + b'\nendstream')
    objs.append(b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>')
    out = bytearray(b'%PDF-1.4\n')
    offs = []
    for i, o in enumerate(objs, start=1):
        offs.append(len(out))
        out += f'{i} 0 obj\n'.encode() + o + b'\nendobj\n'
    xref = len(out)
    out += f'xref\n0 {len(objs) + 1}\n0000000000 65535 f \n'.encode()
    for o in offs:
        out += f'{o:010d} 00000 n \n'.encode()
    out += f'trailer\n<< /Size {len(objs) + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n'.encode()
    return bytes(out)


def main(d: Path) -> None:
    remote, lots = d / 'remote', d / 'lots'
    remote.mkdir(parents=True, exist_ok=True)
    lots.mkdir(parents=True, exist_ok=True)
    files = {
        'syn-region.csv': 'REG,CHEFLIEU,LIBELLE\n91,98001,Région Fictive Une\n92,99001,Région Fictive Deux\n'.encode(),
        'syn-departement.csv': 'DEP,REG,CHEFLIEU,LIBELLE\n98,91,98001,Département Fictif\n99,92,99001,Autre Département Fictif\n'.encode(),
        'syn-commune.csv': ('TYPECOM,COM,REG,DEP,LIBELLE\nCOM,98001,91,98,Commune Fictive Une\nCOM,98002,91,98,Commune Fictive Deux\n'
                            'COMD,98003,91,98,Commune Déléguée Fictive\nCOM,99001,92,99,Commune Fictive Trois\n').encode(),
        'syn-ser.pdf': pdf([['Publication fictive des sylvoecoregions'], ['Legende', 'Z99 Sylvoecoregion fictive de test']]),
        'syn-arrete.pdf': pdf([['Arrete du 4 mars 2020 portant approbation du schema fictif de la region Fictive Une',
                                'NOR : SYNT0000000A Par arrete du ministre fictif', 'Le present arrete entrera en vigueur 4 mois apres sa publication.'],
                               ['Texte non date (copie de travail fictive)', 'Le present arrete entrera en vigueur 4 mois apres sa publication.']]),
        'syn-srgs.pdf': pdf([['Schema fictif de test', 'approuve par arrete fictif le 04/03/2020'], ['Sommaire fictif'], ['Liste fictive', 'COMMUNE FICTIVE UNE']]),
        'syn-annexe.pdf': pdf([['Annexe fictive 1', 'Glossaire fictif : Futaie fictive']]),
    }
    for name, b in files.items():
        (remote / name).write_bytes(b)
    url = lambda n: (remote / n).resolve().as_uri()
    sha = lambda n: hashlib.sha256(files[n]).hexdigest()
    cog = {'lot': 'syn-cog', 'schema': 'corpus-lot-v1', 'description': 'COG fictif (auto-contrôle)', 'is_synthetic': True,
           'files': [{'key': k, 'url': url(n), 'file_name': n, 'media_type': 'text/csv', 'publisher': 'Émetteur fictif'} for k, n in
                     (('syn-cog-region', 'syn-region.csv'), ('syn-cog-departement', 'syn-departement.csv'), ('syn-cog-commune', 'syn-commune.csv'))],
           'cog': {'millesime': '2026-01-01', 'validity_from': '2026-01-01', 'validity_note': 'fictif',
                   'region': {'file': 'syn-cog-region', 'columns': {'code': 'REG', 'name': 'LIBELLE'}},
                   'department': {'file': 'syn-cog-departement', 'columns': {'code': 'DEP', 'name': 'LIBELLE', 'parent_region': 'REG'}},
                   'commune': {'file': 'syn-cog-commune', 'columns': {'code': 'COM', 'name': 'LIBELLE', 'parent_department': 'DEP', 'type': 'TYPECOM'}, 'keep_types': ['COM']}}}
    ser = {'lot': 'syn-ser', 'schema': 'corpus-lot-v1', 'description': 'SER fictive', 'is_synthetic': True,
           'files': [{'key': 'syn-ser-pub', 'url': url('syn-ser.pdf'), 'file_name': 'syn-ser.pdf', 'media_type': 'application/pdf', 'publisher': 'Émetteur fictif'}],
           'ser': [{'code': 'Z99', 'name': 'Sylvoecoregion fictive de test', 'file': 'syn-ser-pub', 'expect_text': ['Z99', 'Sylvoecoregion fictive de test']}]}
    doc = lambda **k: {'rule_family': 'regulatory', 'issuer': 'Émetteur fictif (test)', 'legal_status': 'in_force', **k}
    srgs = {'lot': 'syn-srgs', 'schema': 'corpus-lot-v1', 'description': 'Schéma fictif', 'is_synthetic': True, 'depends_on': ['syn-cog'], 'requires_file_page': True,
            'default_territories': [{'kind': 'region', 'cog_lot': 'syn-cog', 'match': {'name': 'Région Fictive Une'}}],
            'files': [{'key': f'syn-{k}', 'url': url(f'syn-{k}.pdf'), 'file_name': f'syn-{k}.pdf', 'media_type': 'application/pdf', 'publisher': 'Émetteur fictif'}
                      for k in ('arrete', 'srgs', 'annexe')],
            'documents': [
                doc(key='act', file='syn-arrete', document_code='SYN.ACT', document_type='approval_act', edition_as_written='JO fictif', approval_date='2020-03-04',
                    source_verification='official_copy', source_verification_note='copie fictive',
                    title='Arrêté du 4 mars 2020 portant approbation du schéma fictif (copie)', publication_date='2020-03-20', in_force_from='2020-07-20',
                    links=[{'kind': 'copy_of', 'to': 'act-notice'}], citable_file_pages=[1]),
                doc(key='act-notice', file=None, notice_url='https://exemple.invalid/notice/SYN', document_code='SYN.ACT.NOTICE', document_type='approval_act',
                    edition_as_written='notice fictive', approval_date='2020-03-04', approval_act_ref='notice fictive SYN',
                    source_verification='official_notice', source_verification_note='notice fictive vérifiée (test)',
                    title='Arrêté du 4 mars 2020 portant approbation du schéma fictif', publication_date='2020-03-20', in_force_from='2020-07-20'),
                doc(key='annexe-projet', file=None, parent='srgs', document_code='SYN.SRGS.A2', document_type='annex', edition_as_written='projet fictif',
                    title='Annexe fictive en cours d\'approbation', legal_status='draft_text', approval_act_ref='aucune (projet)',
                    source_verification='metadata_only', source_verification_note='projet fictif sans fichier'),
                doc(key='srgs', file='syn-srgs', document_code='SYN.SRGS', document_type='srgs', edition_as_written='fictive', title='Schéma fictif',
                    source_verification='verified_official_source', source_verification_note='fichier fictif',
                    approval_date='2020-03-04', in_force_from='2020-07-20', links=[{'kind': 'approved_by', 'to': 'act-notice'}, {'kind': 'supersedes', 'to': 'old'}]),
                doc(key='annexe', file='syn-annexe', parent='srgs', document_code='SYN.SRGS.A1', document_type='glossary', edition_as_written='fictive', title='Annexe fictive',
                    source_verification='verified_official_source', source_verification_note='fichier fictif'),
                doc(key='old', file=None, territories=[], document_code='SYN.OLD', document_type='srgs', edition_as_written='ancienne', title='Ancien schéma fictif',
                    source_verification='metadata_only', source_verification_note='métadonnées fictives',
                    approval_date='2006-01-01', approval_act_ref='arrêté fictif de 2006', in_force_to='2020-07-20', legal_status='repealed')],
            'citations': [
                {'key': 'titre', 'document': 'act', 'expect_text': 'Arrete du 4 mars 2020 portant approbation', 'purpose': 'titre'},
                {'key': 'nor', 'document': 'act', 'expect_text': 'NOR : SYNT0000000A Par arrete', 'purpose': 'NOR'},
                {'key': 'commune', 'document': 'srgs', 'expect_text': 'COMMUNE FICTIVE UNE', 'purpose': 'pilote'}]}
    srgs['notice_citations'] = [{'key': 'notice-vigueur', 'document': 'act-notice', 'locator': 'notice fictive SYN — disposition d\'entrée en vigueur',
                                 'purpose': 'entrée en vigueur'}]
    for l in (cog, ser, srgs):
        (lots / f"{l['lot']}.json").write_text(json.dumps(l, ensure_ascii=False, indent=2), encoding='utf-8')
    keys = {'syn-cog-region': 'syn-region.csv', 'syn-cog-departement': 'syn-departement.csv', 'syn-ser-pub': 'syn-ser.pdf',
            'syn-arrete': 'syn-arrete.pdf', 'syn-srgs': 'syn-srgs.pdf', 'syn-annexe': 'syn-annexe.pdf'}
    lock = {'schema': 'corpus-sources-lock-v2', 'files': {k: {'sha256': sha(n), 'bytes': len(files[n]), 'status': 'observed', 'validated_by': None, 'validated_at': None,
                                                              'observations': [{'by': 'fixture', 'at': '2026-10-04'}]} for k, n in keys.items()}}
    # Une entrée validée (fictive) pour couvrir les deux statuts de référence.
    lock['files']['syn-srgs'].update({'status': 'validated', 'validated_by': 'humain fictif (test)', 'validated_at': '2026-10-04'})
    (d / 'lock.json').write_text(json.dumps(lock, indent=2), encoding='utf-8')
    (d / 'pilot.json').write_text(json.dumps({'property_name': 'Propriété fictive', 'check_date': '2026-01-01', 'expected_srgs': ['SYN.SRGS'],
                                              'communes': [{'insee': '98001', 'declared': 'Commune Fictive Une'}],
                                              'expected_companions': {'in_force': 3, 'draft_text': 1}, 'ser_claim': {'code': 'Z99', 'where': 'fixture'}}), encoding='utf-8')


if __name__ == '__main__':
    main(Path(sys.argv[1]))
