"""Construit le catalogue hors ligne de la droguerie (assets/catalogue).

Sources gratuites, à télécharger dans un même dossier :
  open4goods-gtin-dataset.csv  https://data.nudger.fr/gtin-open-data.zip (ODbL)
  opf.csv.gz   https://static.openproductsfacts.org/data/en.openproductsfacts.org.products.csv.gz (ODbL)
  obf.csv.gz   https://static.openbeautyfacts.org/data/en.openbeautyfacts.org.products.csv.gz (ODbL)
  eco.csv      https://publicstorage.data.env.service.ec.europa.eu/ecolabel/exports/most-recent-export.csv (CC BY 4.0)
  rappel.csv   https://www.data.gouv.fr/api/1/datasets/r/4975c78c-55fb-43eb-a5d7-71c1d41e9ea5 (Licence Ouverte 2.0)

Usage : pip install duckdb && python tool/build_catalogue.py DOSSIER
"""
import datetime
import gzip
import html
import json
import re
import sys
import unicodedata
from pathlib import Path

import duckdb

OUT = Path(__file__).resolve().parent.parent / 'assets' / 'catalogue'
BLOCK = 4000  # fiches par bloc, soit environ 100 Ko compressés

# L'ordre correspond à `departments` dans lib/data/product.dart.
CATEGORIES = [
    'Entretien', 'Linge', 'Hygiène et beauté', 'Peinture et solvants',
    'Quincaillerie', 'Bricolage et outillage', 'Électricité', 'Cuisine',
    'Maison', 'Jardin', 'Insecticides et nuisibles', 'Non classé',
]

# Termes sans accent ni tiret. Le premier trouvé dans le nom donne le rayon,
# et à position égale le plus long l'emporte (« balai wc » avant « balai »).
TERMS = {
    0: '''nettoyant|nettoyants|nettoyeur|degraissant|detartrant|desinfectant|anticalcaire|anti calcaire|eau de javel|javel|
      detergent|deboucheur|bicarbonate|vinaigre menager|vinaigre blanc|vinaigre d alcool|cristaux de soude|acide citrique|savon noir|
      liquide vaisselle|produit vaisselle|lave vaisselle tablettes|tablettes lave vaisselle|pastilles lave vaisselle|tablette lave vaisselle|
      liquide de rincage|sel regenerant|nettoie tout|lave vitre|lave vitres|lave sol|lave pont|balai|balais|balayette|balai wc|brosse wc|
      serpilliere|serpillieres|lavette|lavettes|chiffon|chiffons|chamoisine|microfibre|plumeau|eponge|eponges|tampon a recurer|paille de fer|
      laine d acier|raclette sol|raclette vitre|raclette a vitre|seau|seaux|gants de menage|gant de menage|gants menagers|bloc wc|gel wc|
      bloc cuvette|desodorisant|desodorisants|cire|encaustique|cirage|shampooing moquette|depoussierant|nettoyant vitres|creme a recurer|
      poudre a recurer|pierre d argile|pierre blanche|alcool menager|entretien bois|entretien cuir|produit d entretien|absorbeur d humidite|
      recharge absorbeur|antimoisissure|anti moisissure|destructeur d odeurs|blanc de meudon|terre de sommieres|ammoniaque''',
    1: '''lessive|lessives|assouplissant|adoucissant|adoucissants|detachant|detachants|savon detachant|percarbonate|blanchissant|
      anti decoloration|lingettes decolor|etendoir|sechoir a linge|sechoir|pince a linge|pinces a linge|epingle a linge|epingles a linge|
      corde a linge|fil a linge|table a repasser|housse table a repasser|housse de table a repasser|panier a linge|corbeille a linge|bac a linge|
      bassine|amidon|eau de repassage|filet a linge|teinture textile|teinture tissu|boules de lavage|rasoir anti bouloche|rouleau anti peluche|brosse a linge''',
    2: '''shampoing|shampooing|shampoings|apres shampoing|apres shampooing|dentifrice|savon|savons|savon de marseille|savonnette|gel douche|
      creme douche|bain moussant|bain douche|gel lavant|deodorant|deodorants|mousse a raser|gel a raser|rasoir jetable|rasoirs jetables|
      lames de rasoir|lame de rasoir|apres rasage|brosse a dents|brosses a dents|bain de bouche|fil dentaire|coton tige|cotons tiges|
      batonnets ouates|coton a demaquiller|disques a demaquiller|cotons demaquillants|lait demaquillant|eau micellaire|demaquillant|creme mains|creme pour les mains|
      lait corporel|lait corps|gel hydroalcoolique|solution hydroalcoolique|serviettes hygieniques|serviette hygienique|tampons hygieniques|protege slip|protege slips|
      pansement|pansements|coton hydrophile|eau de cologne|talc|gel coiffant|laque cheveux|laque coiffante|coloration cheveux|coloration capillaire|
      creme depilatoire|cire depilatoire|dissolvant|vernis a ongles|coupe ongles|lime a ongles|peigne|brosse a cheveux|fleur de douche|
      gant de toilette|pierre ponce|stick levres|baume a levres|creme solaire|couches bebe|lingettes bebe|lingettes intimes|alcool a 70|savon liquide|creme hydratante''',
    3: '''peinture|peintures|lasure|vernis|laque|sous couche|primaire d accrochage|impression murale|diluant|acetone|white spirit|essence f|
      essence de terebenthine|essence c|terebenthine|decapant|huile de lin|huile de teck|teinture bois|teinture a bois|teinture pour bois|saturateur|vitrificateur|
      antirouille|anti rouille|bombe de peinture|aerosol peinture|pinceau|pinceaux|rouleau peinture|rouleau a peindre|rouleau de peinture|rouleau laqueur|manchon|
      spalter|brosse a rechampir|brosse plate|bac a peinture|camion peinture|grille a peinture|ruban de masquage|adhesif de masquage|bache de protection|
      bache peinture|enduit|enduits|rebouchage|rebouche|couteau a enduire|couteau de peintre|alcool a bruler|soude caustique|acide chlorhydrique|
      papier peint|colle papier peint|colorant universel|colorant peinture|traitement bois|xylophene|hydrofuge|badigeon|chaux|bouche pores|nettoyant pinceaux''',
    4: '''vis|boulon|boulons|ecrou|ecrous|rondelle|rondelles|cheville|chevilles|clou|clous|pointes|piton|pitons|crochet|crochets|cadenas|verrou|
      verrous|serrure|serrures|cylindre|charniere|charnieres|paumelle|gond|equerre|equerres|mousqueton|mousquetons|targette|loquet|loqueteau|poignee de porte|poignee de meuble|
      poignee de fenetre|bouton de meuble|rivet|rivets|goupille|tirefond|tire fond|tige filetee|chaine acier|chaine galvanisee|manille|serre cable|tendeur|tendeurs|sandow|
      corde|cordes|cordelette|ficelle|sangle|fil de fer|grillage|roulette|roulettes|patin feutre|patins|patins feutre|butee de porte|cale porte|ferme porte|
      collier de serrage|colliers de serrage|collier plastique|joint|joints|robinet|robinets|mitigeur|flexible de douche|flexible douche|pommeau de douche|douchette|siphon|bonde|
      raccord|raccords|mecanisme wc|mecanisme chasse|robinet flotteur|abattant|abattant wc|teflon|ruban ptfe|filasse|tuyau|boite aux lettres|boite a cles|porte cles etiquette|
      support etagere|tasseau|aimant|ventouse|grille d aeration|cremaillere|embase|bouchon bonde|fixation|fixations''',
    5: '''marteau|maillet|tournevis|pince|pinces|pince multiprise|cle plate|cles plates|cle mixte|cle a molette|cle allen|cles allen|cle a pipe|cliquet|
      douille de serrage|scie|scies|scie a metaux|lame de scie|lames de scie|foret|forets|meche a bois|embout|embouts|embout de vissage|cutter|cutters|lame cutter|lames de cutter|
      metre ruban|metre a ruban|niveau a bulle|niveau laser|ciseau a bois|burin|rabot|lime|rape a bois|serre joint|serre joints|agrafeuse|agrafes|perceuse|visseuse|ponceuse|meuleuse|
      scie sauteuse|scie circulaire|disque a tronconner|disque a poncer|disque abrasif|papier abrasif|papier de verre|abrasif|abrasifs|toile emeri|cale a poncer|truelle|taloche|spatule|
      boite a outils|caisse a outils|coffret outils|escabeau|echelle|treteau|treteaux|marchepied|colle|colles|mastic|mastics|silicone|pistolet a silicone|pistolet a colle|batons de colle|
      adhesif|adhesifs|ruban adhesif|scotch|toile adhesive|degrippant|lubrifiant|graisse|wd 40|huile multi usages|ciment|platre|mortier|gants de travail|gants de protection|
      masque anti poussiere|lunettes de protection|chalumeau|fer a souder|etain|cartouche de gaz|cartouche gaz|bache|baches|diable|outil|outils|mousse expansive|resine epoxy''',
    6: '''ampoule|ampoules|tube fluorescent|tube neon|neon led|reglette led|spot led|lampe de poche|lampe torche|torche|lampe frontale|pile|piles|accu rechargeable|accus rechargeables|chargeur de piles|
      multiprise|multiprises|rallonge electrique|rallonge|prise electrique|prise de courant|prise murale|fiche electrique|fiche male|fiche femelle|bloc multiprise|enrouleur electrique|douille|douilles|douille e27|
      interrupteur|interrupteurs|variateur|fusible|fusibles|disjoncteur|domino electrique|dominos|bornes wago|borne de connexion|boite de derivation|gaine electrique|goulotte|
      cable electrique|fil electrique|minuterie|programmateur prise|detecteur de fumee|carillon|sonnette|starter|attache cable|thermometre|veilleuse''',
    7: '''casserole|casseroles|poele|poeles|cocotte|cocottes|faitout|marmite|sauteuse|wok|crepiere|couvercle|couvercles|passoire|passoires|egouttoir|saladier|saladiers|
      plat a four|moule a gateau|moule a tarte|moule a cake|moule a manque|moule|moules|plaque de cuisson patisserie|fouet|louche|ecumoire|cuillere|cuilleres|cuillere en bois|fourchette|fourchettes|
      couteau|couteaux|couteau de cuisine|couteau office|couteau a pain|menagere|couverts|eplucheur|econome|rape a fromage|rape|presse agrumes|presse ail|ouvre boite|ouvre boites|tire bouchon|decapsuleur|casse noix|
      planche a decouper|verre doseur|doseur|balance de cuisine|minuteur|entonnoir|bocal|bocaux|boite hermetique|boite alimentaire|boite de conservation|bouteille isotherme|thermos|
      gourde|cafetiere|cafetiere italienne|theiere|bouilloire|assiette|assiettes|bol|bols|mug|mugs|tasse|tasses|verre a eau|verres a eau|verre a vin|verres a vin|verres|carafe|pichet|plateau|dessous de plat|
      torchon|torchons|manique|tablier|papier cuisson|papier aluminium|film alimentaire|film etirable|sac congelation|sacs congelation|sachet congelation|sachets congelation|filtre a cafe|filtres a cafe|
      allume gaz|allumettes|tamis|rouleau a patisserie|spatule silicone|ramequin|ramequins|essoreuse a salade|mandoline|moulin a poivre|saliere|beurrier|toile ciree|egouttoir vaisselle''',
    8: '''poubelle|poubelles|sac poubelle|sacs poubelle|sacs poubelles|essuie tout|papier toilette|papier hygienique|mouchoir|mouchoirs|serviette en papier|serviettes en papier|serviettes papier|nappe|nappes|
      paillasson|paillassons|tapis de bain|rideau de douche|barre de douche|tringle|cintre|cintres|porte manteau|patere|pateres|porte serviette|porte savon|distributeur de savon|porte balai|derouleur|
      boite de rangement|bac de rangement|panier de rangement|etagere|housse de rangement|housse vetement|sac sous vide|bougie|bougies|bougie parfumee|chauffe plat|bougeoir|photophore|encens|diffuseur de parfum|
      parfum d interieur|papier d armenie|brule parfum|briquet|briquets|tabouret|panier|cabas|caddie|chariot de course|chariot de courses|boudin de porte|bas de porte|joint de porte|calfeutrage|
      antiderapant|ressort de rideau|epingle|epingles|epingles de surete|aiguille a coudre|aiguilles a coudre|fil a coudre|ruban thermocollant|elastique|elastiques|mercerie|lacets|semelles|semelle|chausse pied|canne|parapluie|
      cendrier|allume feu|allume feux|cube allume feu|ramoneur|buche de ramonage|buche ramonage|soufflet|charbon de bois|liquide allume barbecue|brosse|brosses|porte parapluie|reveil|horloge|cadre''',
    9: '''terreau|engrais|desherbant|graines|semences|gazon|pot de fleurs|pot de fleur|pot a fleurs|jardiniere|soucoupe|bac a fleurs|cache pot|arrosoir|tuyau d arrosage|raccord arrosage|raccord tuyau|pistolet d arrosage|pistolet arrosage|lance d arrosage|
      arroseur|programmateur arrosage|pulverisateur|secateur|cisaille|coupe branches|ebrancheur|rateau|beche|fourche|binette|serfouette|plantoir|transplantoir|gants de jardin|gants jardin|gants de jardinage|pelle|pelles|pioche|brouette|
      fil de coupe|tuteur|tuteurs|lien jardin|raphia|filet jardin|voile hivernage|voile d hivernage|bouillie bordelaise|anti mousse|antimousse|composteur|insecticide jardin|paillage|ecorces de pin|mangeoire|nourriture oiseaux''',
    10: '''insecticide|insecticides|anti moustique|anti moustiques|antimoustique|anti mouche|anti mouches|anti fourmi|anti fourmis|antifourmis|anti cafard|anti cafards|anti mite|anti mites|antimite|antimites|anti puces|anti punaises|
      anti rongeur|anti rongeurs|anti limaces|anti guepes|raticide|souricide|souriciere|rat mort|mort aux rats|tapette|piege a souris|piege a rats|piege a mouches|piege a guepes|piege a fourmis|piege a mites|piege cafards|appat fourmis|appat rongeurs|
      ruban attrape mouche|attrape mouche|attrape mouches|spirale anti moustique|tapette a mouche|tapette a mouches|repulsif|repulsifs|repulsif rongeurs|boules de naphtaline|naphtaline|bois de cedre''',
}

# Hors sujet pour une droguerie : mode, loisirs, auto, informatique, art, meubles.
EXCLUDE = r'''\b(chaussures?|t shirt|tee shirt|tshirt|jouets?|figurines?|maillot|smartphones?|telephones?|iphone|ipad|galaxy|xiaomi|huawei|honor|oppo|redmi|nintendo|xbox|playstation|ps4|ps5|
 coque|etui|tableaux?|affiche|poster|toile imprimee|impression sur toile|diamond|diamant painting|broderie|miniature|lego|carnet|cahier|sac a main|sac a dos|pantalon|lunettes de soleil|moto|motos|scooter|
 voitures?|automobile|par numeros?|tablette tactile|portefeuille|costume|manga|vinyle|deguisement|baskets?|sweat|sandales?|bottes|jeans?|puzzle|vestes?|robe|chemise|pyjama|chaussettes?|
 bague|pendentif|bijoux?|bracelet|collier femme|collier homme|boucles? d oreilles?|guitare|violon|piano|saxophone|trompette|bande dessinee|roman|dvd|blu ray|cd audio|sur toile|cadre photo|dessin anime|tapisserie|
 velo|vtt|toner|cartouche d encre|imprimante|ordinateur|pc portable|telecommande|halloween|noel|samsung|stickers?|autocollant|perruque|ebook|epub|pdf|moteur|retroviseur|suspension|amortisseur|plaquettes? de frein|
 disques? de frein|carburateur|embrayage|pare choc|pare chocs|phares?|essieu|retroprojecteur|televiseur|tv|maquette|pieces? de rechange|piece detachee|peugeot|renault|citroen|bmw|audi|mercedes|volkswagen|toyota|ford|fiat|opel|
 yamaha|kawasaki|honda|suzuki|ktm|ducati|cosplay|playmobil|barbie|peluche|jeu de|jeux|carte postale|livre|cuir veritable|montre|aquarium|piscine|spa|chien|chiens|chat|chats|cheval|equitation|
 canape|fauteuil|matelas|lit|armoire|buffet|commode|chaise|chaises|lustre|suspension luminaire|plafonnier|applique|lampadaire|rouge a levres|mascara|fond de teint|fard|faux cils|perles?|charms?|tatouage|
 refrigerateur|congelateur|lave linge|seche linge|aspirateur|micro ondes|climatiseur|radiateur|chaudiere|camera|casque audio|ecouteurs|enceinte|clavier|souris sans fil|souris gaming|usb|hdmi|bluetooth|
 football|rugby|tennis|golf|surf|ski|yoga|musculation|peche|chasse|airsoft|photo|personnalise|personnalisee|mariage|anniversaire|bebe fille|bebe garcon|pour femme|pour homme|aquarelle|gouache|crypto|trading|occasion|reconditionne|compatible|remorque|tracteur|tondeuse|tronconneuse|literie|couette|duvet|moustiquaire|serigraphie|guirlande|caravane|bateau|pare brise|poele a bois|insert|salle a manger|table basse|bibliotheque|bureau|meuble|meubles|parasol|pergola|abri)\b'''

# Marques courantes en droguerie : gardées même sans offre connue.
BRANDS = '''spontex|starwax|la croix|lacroix|ajax|v33|vileda|spado|briochin|jacques briochin|onyx|onyx bricolage|mr propre|monsieur propre|cif|domestos|harpic|canard|wc net|st marc|saint marc|paic|mir|maison verte|rainett|
 l arbre vert|ecover|sun|finish|calgon|vanish|ariel|skip|persil|le chat|omo|x tra|dash|gama|soupline|lenor|cajoline|eau ecarlate|k2r|dylon|ideal|raid|baygon|kapo|catch|fury|barriere a insectes|caussade|
 marius fabre|le petit marseillais|cadum|dop|palmolive|colgate|signal|sanogyl|elmex|nivea|dove|axe|narta|mennen|gillette|bic|wilkinson|fa|ushuaia|tahiti|sanex|monsavon|dettol|lotus|okay|sopalin|kleenex|moltonel|handy bag|
 dulux|dulux valentine|ripolin|tollens|luxens|julien|syntilor|bondex|xylophene|xyladecor|rubson|sader|uhu|pattex|loctite|super glue 3|tesa|3m|scotch|scotch brite|wd 40|3 en un|geb|toupret|semin|polyfilla|rust oleum|libéron|liberon|blanchon|owatrol|
 nespoli|stanley|facom|bahco|bost|mob|peugeot outillage|wolfcraft|black decker|dremel|master lock|thirard|vachette|abus|duracell|energizer|varta|philips|osram|sylvania|xanlite|legrand|debflex|zenitech|
 tefal|pyrex|duralex|luminarc|arcoroc|le parfait|opinel|sabatier|mastrad|albal|alfapac|guy demarle|bialetti|brabantia|leifheit|rozenbaum|rayen|metaltex|wenko|rotho|bolsius|algoflash|fertiligne|solabiol|substral|kb|naturen|gardena|hozelock|or brun|kiwi|baranne|saphir|famaco|
 eres|mieuxa|decapex|phebus|ceta|sopro|le vrai|gerlon|ecodoo|etamine du lys|la droguerie ecologique|mama bidon|acto|digrain|subito|protecta|williams|mercurochrome|steripan|hansaplast|tampax|always|nana|vania|carolin|o cedar|o'cedar|oust|air wick|febreze|brise|glade|ambi pur|minidou|carolin|terra|bref|decolor stop|humydry|propolis|instanet|oxi action|solivaisselle|cillit bang|viakal|antikal|destop|super croix|pouce'''


# Vendeurs de place de marché : codes fictifs et noms à rallonge, jamais en rayon.
SELLERS = r'^(manomano( fr)?|vidaxl|cdiscount( fr)?|oem|truvo|sorruder|blyno|chaft|motul|yonis|damaku|aimoonsa|lumalea|metaltop|france vitre|relaxdays|costway|homcom|outsunny|vevor|songmics|vasagle|aosom|tulup|online store|generic|generique|non renseigne|planete discount|tectake|dcraft|decoshop26|helloshop26|hucoco|stihl|lemken|moraco|ipone|belgom|gs27|adnauto|clp|aliexpress|temu|shein|amazon|amazonbasics|ebay)$'


def plain(text):
    text = unicodedata.normalize('NFKD', text.lower())
    text = ''.join(c for c in text if not unicodedata.combining(c))
    return re.sub(r'[^a-z0-9]+', ' ', text).strip()


def flat(pattern):
    return re.sub(r'\s*\n\s*', '', pattern)


LOOKUP = {t.strip(): k for k, v in TERMS.items() for t in flat(v).split('|')}
# L'alternance prend le premier motif : les termes longs passent devant.
TERM_RE = r'\b(' + '|'.join(sorted(LOOKUP, key=len, reverse=True)) + r')\b'
TERM = re.compile(TERM_RE)
OUTSIDE = re.compile(flat(EXCLUDE))


def classify(name):
    text = plain(name)
    if OUTSIDE.search(text):
        return None
    # Le nom du produit est en tête. Plus loin, le terme décrit un accessoire.
    found = TERM.search(text[:48])
    return LOOKUP[found.group(1)] if found else None


def valid(code):
    digits = [int(c) for c in reversed(code)]
    return sum(d * (3 if i % 2 else 1) for i, d in enumerate(digits)) % 10 == 0


def clean(text, limit):
    text = html.unescape(html.unescape(text or ''))
    text = re.sub(r'<[^>]*>|[\x00-\x1f\x7f]+', ' ', text).replace('�', '')
    text = re.sub(r'\s+', ' ', text).strip(' -–|,;.')
    if len(text) > limit:
        text = text[:limit].rsplit(' ', 1)[0].rstrip(' -–|,;') + '…'
    return text


def tidy_case(text):
    letters = [c for c in text if c.isalpha()]
    if len(letters) > 4 and sum(c.isupper() for c in letters) / len(letters) > .8:
        text = text.capitalize() if ' ' in text else text.title()
    return text


def brand_name(text):
    text = clean((text or '').split(',')[0], 40)
    if text.lower() in ('', 'generique', 'générique', 'aucune', 'sans marque', 'no name', 'noname', 'unbranded', 'n/a', 'na'):
        return ''
    return text if len(text) <= 4 else (text.title() if text.isupper() or text.islower() else text)


def nudger(con, folder):
    name = r"regexp_replace(strip_accents(lower(name)), '[^a-z0-9]+', ' ', 'g')"
    brand = r"regexp_replace(strip_accents(lower(coalesce(brand,''))), '[^a-z0-9]+', ' ', 'g')"
    outside = flat(EXCLUDE).replace("'", "''")
    brands = '|'.join(sorted({plain(b) for b in flat(BRANDS).split('|')}))
    sql = f"""
      WITH raw AS (
        SELECT gtin, brand, name, gs1_country country, try_cast(offers_count AS INT) offers,
          last_updated updated, {name} plain, {brand} b
        FROM read_csv('{folder}/open4goods-gtin-dataset.csv', header=true, all_varchar=true,
          strict_mode=false, quote='"', escape='"', delim=',', ignore_errors=true, maximum_line_size=1048576)
        WHERE length(gtin) IN (8, 12, 13) AND length(name) BETWEEN 4 AND 160
          AND coalesce(gtinType, '') NOT LIKE 'ISBN%' AND gtin NOT LIKE '978%' AND gtin NOT LIKE '979%'
      ), kept AS (
        SELECT *, regexp_matches(b, '^({brands})$') known FROM raw
      )
      SELECT gtin, brand, name, known FROM kept
      WHERE (known OR (offers > 0 AND (country = 'FR' OR offers > 1)))
        AND (known OR regexp_matches(left(plain, 48), '{TERM_RE}')) AND NOT regexp_matches(b, '{SELLERS}')
        AND NOT regexp_matches(plain, '{outside}')"""
    cursor = con.execute(sql)
    while rows := cursor.fetchmany(50000):
        yield from rows


def facts(con, path):
    return con.execute(f"""
      SELECT code, product_name, quantity, brands_en, concat_ws(' ', main_category, categories_tags)
      FROM read_csv('{path}', delim='\t', all_varchar=true, header=true, quote='',
        ignore_errors=true, strict_mode=false)
      WHERE countries_tags LIKE '%france%' AND length(product_name) > 2""").fetchall()


ECO_GROUPS = {
    'Laundry detergents': 1, 'Industrial and Institutional Laundry Detergents': 1,
    'Hard Surface Cleaning Products': 0, 'Hand dishwashing detergents': 0, 'Dishwasher Detergents': 0,
    'Industrial and Institutional Dishwasher Detergents': 0, 'Cosmetic Products': 2, 'Rinse-off Cosmetic Products': 2,
    'Absorbent hygiene products': 2, 'Tissue Paper and Tissue Products': 8,
    'Decorative paints, varnishes, and related products (2014 criteria)': 3,
}
OPF_WORDS = re.compile(r'laptop|phone|book|cigarette|tobacco|game|dvd|washing-machine|vacuum|published|printed|toy|computer|television|medicine|complement|shoe|clothing|biscuit|chocolat|snack|beverage|boisson|food-supplement|dictionnaire|livre|alcohol-free')


def build(folder):
    con = duckdb.connect()
    con.execute("SET memory_limit='6GB'; SET preserve_insertion_order=false")
    items = {}

    def put(code, name, brand, category, source):
        if not (code or '').isdigit() or len(code) not in (8, 12, 13) or not valid(code):
            return
        if code.startswith(('978', '979')):  # livres
            return
        name, brand = tidy_case(clean(name, 90)), brand_name(brand)
        if len(name) < 4 or not re.search(r'[A-Za-zÀ-ÿ]{3}', name):
            return
        items[int(code)] = (name, brand, category, source)

    count = {}
    # Les sources collaboratives françaises, plus soignées, passent après Nudger.
    for gtin, brand, name, known in nudger(con, folder):
        category = classify(name)
        # Une marque de droguerie reste utile même si son nom ne dit pas le rayon.
        if category is not None or known:
            put(gtin, name, brand, 11 if category is None else category, 'N')
    count['Nudger'] = len(items)

    for file, source, default in (('opf.csv.gz', 'P', 11), ('obf.csv.gz', 'B', 2)):
        n = 0
        for code, name, quantity, brand, tags in facts(con, f'{folder}/{file}'):
            category = classify(name)
            if category is None:
                if OPF_WORDS.search(tags or '') or OUTSIDE.search(plain(name)):
                    continue
                category = default
            if source == 'B' and category not in (0, 1):
                category = 2
            quantity = clean(quantity, 18)
            if re.search(r'\d\s*[a-zA-Z]', quantity) and plain(quantity).replace(' ', '') not in plain(name).replace(' ', ''):
                name = f'{name} {quantity}'
            put(code, name, brand, category, source)
            n += 1
        count[file] = n

    n = 0
    for group, code, name, company in con.execute(f"""
        SELECT group_name, code_value, product_or_service_name, company_name
        FROM read_csv('{folder}/eco.csv', delim=';', all_varchar=true, header=true, ignore_errors=true)
        WHERE code_type LIKE 'EAN%' OR code_type LIKE 'GTIN%'""").fetchall():
        code = re.sub(r'\D', '', code)
        if len(code) == 14 and code[0] == '0':
            code = code[1:]
        if group not in ECO_GROUPS or len(code) not in (8, 12, 13) or not valid(code):
            continue
        n += 1
        known = items.get(int(code))
        if known:
            items[int(code)] = (*known[:3], known[3] + 'E')
        else:
            put(code, name, '', ECO_GROUPS[group], 'EE')
    count['eco.csv'] = n

    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob('*.bin'):
        old.unlink()

    def write(name, text):
        (OUT / name).write_bytes(gzip.compress(text.encode('utf8'), 9, mtime=0))

    codes = sorted(items)
    starts = []
    for i in range(0, len(codes), BLOCK):
        block = codes[i:i + BLOCK]
        starts.append(block[0])
        write(f'{i // BLOCK:04}.bin', '\n' + ''.join(
            '\t'.join((str(c), items[c][0], items[c][1], str(items[c][2]), items[c][3])) + '\n' for c in block))

    recalls = {}
    for code, date, brand, label, reason, advice in con.execute(f"""
        SELECT #1, date_publication, marque_produit, libelle, motif_rappel, conduites_a_tenir_par_le_consommateur
        FROM read_csv('{folder}/rappel.csv', delim=';', all_varchar=true, header=true, ignore_errors=true, strict_mode=false)
        WHERE categorie_produit NOT IN ('alimentation', 'automobiles et moyens de déplacement', 'vêtements, mode, epi')
        ORDER BY date_publication""").fetchall():
        if code and code.isdigit() and len(code) in (8, 11, 12, 13, 14):
            recalls[int(code)] = [(date or '')[:10], *(
                clean((t or '').replace('¤', ', ').replace('|', ', '), n)
                for t, n in ((label, 120), (reason, 260), (advice, 200)))]
    write('rappels.bin', ''.join(f'{c}\t' + '\t'.join(v) + '\n' for c, v in sorted(recalls.items())))
    write('index.bin', json.dumps({
        'date': datetime.date.today().isoformat(), 'count': len(codes), 'recalls': len(recalls),
        'categories': CATEGORIES, 'starts': starts}, ensure_ascii=False))

    size = sum(f.stat().st_size for f in OUT.glob('*.bin'))
    print(count, f'{len(codes)} références, {len(recalls)} rappels, {size / 1e6:.1f} Mo')
    per = {}
    for v in items.values():
        per[CATEGORIES[v[2]]] = per.get(CATEGORIES[v[2]], 0) + 1
    print(per)
    return items


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf8')
    build(Path(sys.argv[1]).as_posix())
