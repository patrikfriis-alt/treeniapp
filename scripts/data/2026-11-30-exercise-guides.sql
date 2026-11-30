-- Exercise guides ("ohjepankki"), 34 rows — the exact SQL run on main (TreeniApp) 2026-11-30.
-- Source: the user's ohjepankki-t1.sql … t5.sql, concatenated in order. One change from the
-- source: in T5 'Rannekääntö käsipainoilla' → 'Rannekääntö' (the live program/history name).
-- Needs migration 20261201_exercise_guides.sql. Order matters: T5 must run after T1/T2 (its two
-- "(lisätreeni)" rows are copied from them). Safe to re-run (on conflict … do update).
-- For beta: run the migration first, then this file.

-- Ohjepankki: T1 (8 liikettä). Aja vasta kun exercise_guides-taulu on luotu.
-- Tekstit ovat lyhyitä; rivit joiden alussa "- " näytetään luettelona.
-- video_search-saraketta ei käytetä (ei videolinkkejä).

insert into exercise_guides (exercise_name, setup, execution, mistakes, elbow_note) values

('Rintapunnerruslaite',
$$- Säädä istuin niin, että kahvat ovat rinnan keskikorkeudella
- Selkä ja pylly penkkiä vasten, lavat taakse ja alas
- Jalat tukevasti lattialla$$,
$$- Työnnä kahvat eteen, ranteet suorina kyynärvarsien jatkona
- Älä lukitse kyynärpäitä täysin
- Lasku hallitusti 2–3 sekunnissa
- Jätä 1–3 toistoa varalle$$,
$$- Olkapäät nousevat korviin
- Pylly nousee penkistä ja alaselkä kaareutuu
- Painot heitetään vauhdilla$$,
null),

('Smith-penkki tasainen',
$$- Aseta penkki niin, että tanko laskeutuu rinnan alaosaan (nännien tasolle)
- Lavat taakse ja alas, jalat tukevasti lattiassa, pieni kaari selässä
- Ote hieman olkapäitä leveämpi
- Säädä pysäytystapit rinnan korkeudelle$$,
$$- Laske tanko hallitusti rintaan, kyynärpäät noin 45–60° vartalosta
- Työnnä ylös niin, että lavat pysyvät penkissä
- Jätä 1–3 toistoa varalle$$,
$$- Kyynärpäät suoraan sivulle
- Pylly irtoaa penkistä
- Tanko laskeutuu liian ylös kohti kaulaa$$,
null),

('Pec Deck (rintalaite)',
$$- Säädä istuin niin, että kahvat ovat rinnan korkeudella
- Selkä tukea vasten, lavat taakse
- Kyynärpäät hieman koukussa$$,
$$- Vie kädet yhteen rinnan edessä ja purista rintalihaksia
- Palaa hallitusti 2–3 sekunnissa, kunnes rinta venyy mukavasti
- Älä anna painopinon levätä alhaalla$$,
$$- Liian syvä venytys, olkapäät työntyvät eteen
- Heilautus vauhdilla
- Olkapäät nousevat korviin$$,
null),

('Smith-pystypunnerrus',
$$- Penkki lähes pystyyn, istu tangon alle selkä tukea vasten
- Säädä penkin paikka niin, että tanko kulkee suoraan pään yläpuolella
- Ote hieman olkapäitä leveämpi, ranteet suorina
- Pysäytystapit leuan tasolle$$,
$$- Laske tanko hallitusti leuan tasolle
- Työnnä ylös, älä lukitse kyynärpäitä
- Jätä 1–3 toistoa varalle$$,
$$- Alaselkä kaareutuu voimakkaasti
- Tanko liian edessä tai takana
- Kyynärpäät lukkoon ylhäällä$$,
null),

('Kaapelivipunostot sivuille',
$$- Talja alimmalle, seiso sivuttain taljaan nähden
- Tartu kauemmalla kädellä ristiin
- Kevyt etunoja, kyynärpää lievästi koukussa$$,
$$- Nosta käsi sivulle olkapään korkeuteen, kyynärpää johtaa liikettä
- Lasku hallitusti 2–3 sekunnissa
- Kevyt paino ja puhdas tekniikka$$,
$$- Heilautus vartalolla
- Olkapää nousee korvaan
- Käsi nousee olkapään yli$$,
null),

('Ojentajapunnerrus taljassa (kapea ote)',
$$- Talja ylimmäiseksi, kapea ote tai V-tanko
- Kyynärpäät kylkiä vasten, kevyt etunoja
- Vakaa asento, jalat hieman erillään$$,
$$- Työnnä alas, kunnes kyynärpäät ovat suorat, ja purista ojentajia
- Kyynärpäät pysyvät paikoillaan
- Nosta hitaasti takaisin kyynärpäiden tasolle$$,
$$- Kyynärpäät liikkuvat eteen ja taakse
- Vartalo heilauttaa painoa
- Ranteet taipuvat$$,
null),

('Ojentajapunnerrus taljassa köydellä',
$$- Talja ylimmäiseksi, ruokaköysi
- Kyynärpäät kylkiä vasten, kevyt etunoja$$,
$$- Työnnä köysi alas ja levitä päät lopussa hieman sivuille
- Purista ojentajia hetki
- Nosta hitaasti takaisin ylös$$,
$$- Kyynärpäät nousevat sivuille
- Vartalo heilauttaa painoa
- Paino liian raskas liikeradan lyhentämiseksi$$,
null),

('Jalkaprässi',
$$- Selkä ja alaselkä tukea vasten, pylly kiinni istuimessa
- Jalat olkapäiden leveydellä, kokonaiset jalkapohjat alustalla
- Vapauta turvatuet$$,
$$- Laske hallitusti, kunnes polvet ovat noin 90° tai kunnes alaselkä on vielä tuessa
- Työnnä ylös ilman, että polvet lukkiutuvat
- Polvet osoittavat samaan suuntaan kuin varpaat$$,
$$- Pylly irtoaa ja alaselkä pyöristyy alhaalla
- Polvet lukkoon ylhäällä
- Polvet kaatuvat sisäänpäin$$,
null)

on conflict (exercise_name) do update set
  setup = excluded.setup,
  execution = excluded.execution,
  mistakes = excluded.mistakes,
  elbow_note = excluded.elbow_note;


-- Ohjepankki: T2 (8 liikettä). Aja vasta kun exercise_guides-taulu on luotu.
-- Rivit joiden alussa "- " näytetään luettelona. Ei videolinkkejä.

insert into exercise_guides (exercise_name, setup, execution, mistakes, elbow_note) values

('Trap bar -maastaveto',
$$- Seiso tangon keskellä, jalat lonkkaleveydellä
- Lonkat alas, rinta ylös, selkä suorana ja lavat hieman taakse
- Ote kahvoista keskeltä, kädet suorina$$,
$$- Työnnä lattiaa jaloillasi ja ojenna lonkat ja polvet yhtä aikaa
- Tanko pysyy lähellä vartaloa, ylhäällä seiso suorana ilman yliojennusta
- Lasku hallitusti: lonkka taakse, polvet mukaan
- Jätä 2–3 toistoa varalle$$,
$$- Alaselkä pyöristyy
- Lonkat nousevat ennen rintaa
- Ylhäällä nojataan taakse$$,
$$- Käsien tehtävä on vain pitää kiinni. Käytä remmejä, jos ote tai kyynärpäät väsyvät$$),

('Rintatuettu käsipainosoutu',
$$- Penkki 30–45° kallelle, makaa vatsallasi rinta penkin yläosaa vasten
- Jalat lattiassa tai penkin tukena
- Käsipainot roikkuvat suoraan olkapäiden alla, kämmenet kohti toisiaan$$,
$$- Vedä kyynärpäät kohti lonkkia (leveä selkä) tai sivuille (yläselkä) ja purista lapoja yhteen
- Rinta pysyy penkissä koko ajan
- Laske 2–3 sekunnissa, lavat avautuvat alhaalla$$,
$$- Heilautus tai rinta irtoaa penkistä
- Olkapäät nousevat korviin
- Liian raskas paino, liikerata lyhenee$$,
$$- Käytä remmejä alusta asti. Neutraali ote on yleensä kyynärpäille kevyempi kuin suora tanko$$),

('Alatalja vivullinen',
$$- Säädä istuin niin, että kahvat ovat rinnan korkeudella
- Rinta tukea vasten, jalat tukevasti$$,
$$- Vedä kyynärpäät taakse ja purista lapoja yhteen
- Lasku hallitusti, lavat venyvät alhaalla
- Jätä 1–3 toistoa varalle$$,
$$- Vartalo heiluu mukana
- Olkapäät nousevat korviin
- Liikerata jää lyhyeksi$$,
$$- Käytä remmejä tai kevyttä otetta, jos kyynärpäät tai kyynärvarret väsyvät$$),

('Hauiskääntö käsipainoilla kaltevalla penkillä',
$$- Penkki noin 45–60° kallelle, selkä ja hartiat tukea vasten
- Käsipainot roikkuvat suorina, kyynärpäät hieman taakse kehon linjaa$$,
$$- Käännä kämmenet ylöspäin noustessa ja purista hauista
- Kyynärpäät pysyvät paikoillaan
- Lasku hallitusti 2–3 sekunnissa$$,
$$- Kyynärpäät liikkuvat eteen
- Heilautus vartalolla
- Lasku liian nopea$$,
$$- Pysäytä lasku ennen täyttä ojennusta, jos kyynärtaive tuntuu. Jos se kipeytyy seuraavana päivänä, vähennä painoa$$),

('Reverse Pec Deck',
$$- Istu rintakehä tyynyä vasten, kahvat olkapäiden korkeudella
- Kyynärpäät hieman koukussa$$,
$$- Vedä kädet sivulle ja taakse ja purista takaolkapäitä
- Lasku hallitusti, älä anna painojen levätä alhaalla$$,
$$- Vartalo heiluu mukana
- Olkapäät nousevat korviin
- Liian raskas paino, liike tulee yläselästä$$,
null),

('Reiden koukistuslaite',
$$- Säädä tyyny nilkkojen yläpuolelle
- Polvet laitteen pyörimisakselin kohdalla
- Lantio pysyy penkissä$$,
$$- Vedä kantapäät kohti pakaroita ja lasku 2–3 sekunnissa
- Pakan loppuessa: tee yhdellä jalalla kerrallaan$$,
$$- Lantio nousee penkistä
- Heilautus
- Liikerata jää lyhyeksi$$,
null),

('Smith-pohjenousu korokkeella',
$$- Smith-tanko hartioille, jalkaterän etuosa korokkeella, kantapäät vapaasti alhaalla
- Seiso suorana, polvet suorina$$,
$$- Nouse varpaille ylös asti ja pysähdy ylhäällä hetki
- Laske alas venytykseen asti ja pysähdy alhaalla 1–2 sekuntia
- Hallittu liike ilman kimmoa$$,
$$- Lyhyt liikerata
- Polvet taipuvat
- Kimmo alhaalta$$,
null),

('Landmine-kierto',
$$- Tanko holkkiin, seiso tangon pään edessä jalat hartioiden leveydellä
- Pidä tangon päätä molemmin käsin rinnan edessä, kädet lähes suorina
- Kevyt paino$$,
$$- Kierrä vartaloa kaaressa lonkalta toiselle, jalat kääntyvät mukana
- Liike tulee keskivartalosta ja lonkista, ei käsistä
- Hidas ja hallittu$$,
$$- Kädet tekevät työn
- Polvet lukossa tai selkä notkolla
- Liian raskas paino, vartalo ei hallitse liikettä$$,
$$- Suorat kädet ja ote kuormittavat kyynärvarsia kevyesti. Jos tuntuu, vähennä painoa$$)

on conflict (exercise_name) do update set
  setup = excluded.setup,
  execution = excluded.execution,
  mistakes = excluded.mistakes,
  elbow_note = excluded.elbow_note;


-- Ohjepankki: T3, vain uudet liikkeet (Pec Deck, Kaapelivipunostot ja Landmine-kierto ovat jo T1/T2-tiedostoissa).
-- Aja vasta kun exercise_guides-taulu on luotu. Ei videolinkkejä.

insert into exercise_guides (exercise_name, setup, execution, mistakes, elbow_note) values

('Smith-kalteva penkki',
$$- Penkki noin 30° kallelle, tanko laskeutuu ylärinnalle (rintalastan yläosa)
- Lavat taakse ja alas, jalat tukevasti lattiassa
- Ote hieman olkapäitä leveämpi, pysäytystapit rinnan korkeudelle$$,
$$- Laske tanko hallitusti ylärintaan, kyynärpäät noin 45–60° vartalosta
- Työnnä ylös niin, että lavat pysyvät penkissä
- Jätä 1–3 toistoa varalle$$,
$$- Penkki liian jyrkällä (yli 45°), jolloin olkapäät ottavat työn
- Tanko laskeutuu kaulalle tai liian ylös
- Pylly irtoaa penkistä$$,
null),

('Kaapeli-reverse fly (yksikätinen)',
$$- Talja rinnan tai olkapään korkeudelle
- Seiso sivuttain ja tartu vastakkaisella kädellä ristiin (oikea käsi vasempaan kahvaan)
- Käsi vartalon edessä, kyynärpää hieman koukussa$$,
$$- Vedä käsi sivulle ja taakse, kyynärpää johtaa, ja purista takaolkapäätä
- Älä käännä vartaloa mukaan
- Lasku hallitusti niin, että jännitys säilyy koko ajan$$,
$$- Yläselkä tai trapezius ottaa työn: laske kyynärpäätä ja kevennä painoa
- Heilautus vartalolla
- Liian raskas paino$$,
$$- Käsi on lähes suora, joten kyynärpäät kuormittuvat vähän. Kevyt ote riittää$$),

('Vipunostot käsipainoilla sivulle',
$$- Seiso kevyessä etunojassa, kyynärpäät hieman koukussa
- Käsipainot sivuilla, kevyt paino$$,
$$- Nosta kädet sivulle olkapäiden korkeuteen, kyynärpäät johtavat liikettä
- Lasku hallitusti 2–3 sekunnissa$$,
$$- Heilautus vartalolla
- Nosto olkapäiden yläpuolelle, jolloin trapezius ottaa työn
- Liian painavat painot$$,
null),

('Kaapeli ojentajat pään yli',
$$- Talja ylös, ruokaköysi tai suora kahva
- Selkä taljaan päin, askel eteen, kevyt etunoja
- Kyynärpäät osoittavat eteen ja pysyvät lähellä päätä$$,
$$- Ojenna kädet eteen ja ylös ja purista ojentajia
- Kyynärpäät pysyvät paikoillaan
- Palaa hitaasti takaisin venytykseen$$,
$$- Kyynärpäät leviävät sivuille
- Alaselkä kaareutuu
- Liian raskas paino, liikerata lyhenee$$,
$$- Venytys kuormittaa kyynärpäitä. Jos ne tuntuvat, rajoita venytystä ja kevennä painoa$$),

('Takakyykky',
$$- Telineen tanko noin rintalastan korkeudelle
- Aseta turvatapit niin, että tanko osuu niihin pohjalla (treenaat yksin: käytä aina)
- Tanko ylälavalla, jalat hartioiden leveydellä, varpaat hieman ulospäin
- Ote leveämpi, kyynärpäät alas ja taakse$$,
$$- Aloita liike lonkat taakse ja polvet varpaiden suuntaan
- Laske hallitusti, kunnes reidet ovat vähintään vaakatasossa tai niin syvälle kuin selkä pysyy suorana
- Työnnä lattiasta ylös rinta edellä
- Jätä aluksi 2–3 toistoa varalle$$,
$$- Polvet kaatuvat sisäänpäin
- Alaselkä pyöristyy pohjalla
- Kantapäät irtoavat lattiasta
- Painoa nostetaan liian nopeasti tauon jälkeen$$,
$$- Jos tanko tuntuu kyynärpäissä tai ranteissa, kokeile leveämpää otetta tai kämmeniä auki$$)

on conflict (exercise_name) do update set
  setup = excluded.setup,
  execution = excluded.execution,
  mistakes = excluded.mistakes,
  elbow_note = excluded.elbow_note;


-- Ohjepankki: T4, vain uudet liikkeet (Alatalja vivullinen ja Landmine-kierto ovat jo T2-tiedostossa).
-- Aja vasta kun exercise_guides-taulu on luotu. Ei videolinkkejä.

insert into exercise_guides (exercise_name, setup, execution, mistakes, elbow_note) values

('Ylätaljalaite leveä ote',
$$- Säädä reisituki tiukasti reisien päälle
- Leveä ote (noin 1,5 × olkapäiden leveys), kämmenet poispäin
- Istu suorana, kevyt nojaus taaksepäin$$,
$$- Vedä tanko ylärintaan, kyynärpäät alas ja kohti lonkkia
- Purista lapoja alas ja yhteen
- Lasku hallitusti, kädet suoriksi ja lavat venyvät
- Jätä 1–3 toistoa varalle$$,
$$- Vartalo heiluu taakse mukana
- Olkapäät nousevat korviin
- Tanko vedetään niskan taakse$$,
$$- Käytä remmejä, jos ote tai kyynärpäät väsyvät ennen selkää$$),

('Yksikätinen soutulaite',
$$- Säädä istuin ja rintatuki niin, että kahva on rinnan korkeudella
- Rinta tukea vasten, käsi suorana alussa$$,
$$- Vedä kyynärpää taakse ja purista lapaa
- Lasku hallitusti, lapa venyy alhaalla
- Kummallakin kädellä on oma vipu ja oma paino: tee molemmat samaan aikaan tai vuorotellen
- Tee sarja loppuun heikomman puolen mukaan$$,
$$- Vartalo kiertyy mukana
- Olkapää nousee korvaan
- Liikerata jää lyhyeksi$$,
$$- Käytä remmiä tai kevyttä otetta, jos kyynärvarsi väsyy$$),

('Hauiskääntö kaapelilla',
$$- Talja alimmaksi, suora tanko, EZ-tanko tai köysi
- Seiso talja edessäsi (katse taljaan päin), selkä suorana, kyynärpäät kylkiä vasten$$,
$$- Käännä kahva ylös ja purista hauista
- Lasku 2–3 sekunnissa
- Kyynärpäät pysyvät paikoillaan$$,
$$- Kyynärpäät liikkuvat eteen
- Heilautus vartalolla
- Liian raskas paino$$,
$$- Jos kyynärtaipe tuntuu, pysäytä lasku ennen täyttä ojennusta ja vähennä painoa$$),

('Suorin jaloin maastaveto (SJMV)',
$$- Tanko telineeltä lantion edessä, käytä remmejä
- Jalat lonkkaleveydellä, polvet pehmeästi koukussa
- Rinta ylös, lavat taakse$$,
$$- Työnnä lantiota taakse, tanko liukuu reisiä pitkin
- Laske, kunnes takareisi venyy (yleensä polvien alapuolelle), selkä suorana
- Nouse ajamalla lantio eteen ja purista pakaroita
- Aloita kevyellä painolla$$,
$$- Alaselkä pyöristyy
- Polvet taipuvat kyykkyyn
- Tanko loitolla vartalosta$$,
$$- Ote on pitkä isometrinen kuorma kyynärvarsille. Käytä remmejä ja aloita kevyesti. Jos kyynärpäät kipeytyvät, jätä liike pois siltä jaksolta$$),

('Reiden ojennuslaite',
$$- Säädä selkätuki niin, että polvet ovat laitteen akselin kohdalla
- Tyyny nilkkojen yläpuolelle$$,
$$- Ojenna polvet ja purista etureittä ylhäällä hetki
- Lasku 2–3 sekunnissa
- Pakan loppuessa: tee yhdellä jalalla kerrallaan$$,
$$- Heilautus
- Lantio nousee istuimesta
- Polvet lukitaan voimalla ylhäällä$$,
null),

('Pohjenostot laitteessa',
$$- Istu, polvet noin 90°, tyyny reisien päällä
- Jalkaterän etuosa alustalla, kantapäät vapaasti alhaalla$$,
$$- Nouse varpaille ylös asti ja pysähdy ylhäällä hetki
- Laske venytykseen ja pysähdy alhaalla 1–2 sekuntia
- Hallittu liike ilman kimmoa$$,
$$- Lyhyt liikerata
- Kimmo alhaalta
- Polvet liikkuvat$$,
null)

on conflict (exercise_name) do update set
  setup = excluded.setup,
  execution = excluded.execution,
  mistakes = excluded.mistakes,
  elbow_note = excluded.elbow_note;


-- Ohjepankki: T5. AJA VASTA KUN T1- JA T2-TIEDOSTOT OVAT JO AJETTU (lopun kaksi "(lisätreeni)"-riviä kopioidaan niistä).
-- Ei videolinkkejä. Hauiskääntö kaltevalla penkillä, ojentajapunnerrus köydellä ja Smith-pohjenousu ovat jo aiemmissa tiedostoissa.

insert into exercise_guides (exercise_name, setup, execution, mistakes, elbow_note) values

('Yksikätinen hauiskääntö kaapelilla',
$$- Talja alimmaksi, yksinkertainen kahva
- Seiso sivuttain, kyynärpää kylkeä vasten$$,
$$- Käännä kahva ylös ja purista hauista
- Lasku 2–3 sekunnissa
- Tee molemmille käsille sama toistomäärä$$,
$$- Kyynärpää liikkuu eteen
- Heilautus vartalolla
- Liian raskas paino$$,
$$- Jos kyynärtaipe tuntuu, pysäytä lasku ennen täyttä ojennusta ja vähennä painoa$$),

('Yksikätinen kaapeliojennus',
$$- Talja ylimmäiseksi, yksinkertainen kahva
- Kyynärpää kylkeä vasten, kevyt etunoja$$,
$$- Työnnä käsi alas, kunnes kyynärpää on suora, ja purista ojentajaa
- Kyynärpää pysyy paikallaan
- Nosta hitaasti takaisin kyynärpään tasolle
- Tee molemmille käsille sama toistomäärä$$,
$$- Kyynärpää liikkuu eteen ja taakse
- Vartalo kiertyy tai heiluu
- Ranne taipuu$$,
null),

('Yksikätinen taljaveto selälle',
$$- Kallistettava penkki 30–45° taljan eteen, talja matalalle
- Makaa vatsallasi, rinta penkkiä vasten, vapaa käsi tukee penkkiä
- Käsi suorana alussa$$,
$$- Vedä kyynärpää taakse kohti lonkkaa ja purista lapaa
- Rinta pysyy penkissä
- Lasku hallitusti, lapa venyy alhaalla
- Tee molemmille käsille sama toistomäärä$$,
$$- Rinta irtoaa penkistä
- Vartalo kiertyy mukana
- Olkapää nousee korvaan$$,
$$- Käytä remmiä tai kevyttä otetta, jos kyynärvarsi väsyy$$),

('Käänteinen hauiskääntö EZ-tangolla',
$$- EZ-tanko, ote päältä (kämmenet alaspäin), hartioiden leveydellä
- Seiso suorana, kyynärpäät kylkiä vasten$$,
$$- Käännä tanko ylös, ranteet suorina kyynärvarsien jatkona
- Lasku 2–3 sekunnissa
- Kevyt paino$$,
$$- Ranteet taipuvat
- Heilautus vartalolla
- Liian raskas paino$$,
$$- Kuormittaa kyynärvarren ulkopuolta ja ojentajia. Jos kyynärpään ulkopuoli tuntuu, jätä liike pois$$),

('Rannekääntö',
$$- Istu, kyynärvarret polvien tai penkin päällä, kämmenet ylöspäin
- Ranteet reunan yli, kevyt käsipaino$$,
$$- Käännä ranteet ylös ja laske hallitusti koko liikeradalla
- Kyynärvarret pysyvät paikoillaan$$,
$$- Kyynärvarret nousevat tuelta
- Heilautus
- Liian raskas paino$$,
$$- Jos kyynärpäät tai kyynärvarret kipeytyvät, jätä liike pois$$)

on conflict (exercise_name) do update set
  setup = excluded.setup,
  execution = excluded.execution,
  mistakes = excluded.mistakes,
  elbow_note = excluded.elbow_note;

-- "(lisätreeni)"-nimet käyttävät samaa ohjetta kuin vastaavat liikkeet. Kopioidaan T1/T2-riveiltä.
insert into exercise_guides (exercise_name, setup, execution, mistakes, elbow_note)
select 'Kaapelivipunostot sivuille (lisätreeni)', setup, execution, mistakes, elbow_note
from exercise_guides where exercise_name = 'Kaapelivipunostot sivuille'
on conflict (exercise_name) do update set
  setup = excluded.setup, execution = excluded.execution,
  mistakes = excluded.mistakes, elbow_note = excluded.elbow_note;

insert into exercise_guides (exercise_name, setup, execution, mistakes, elbow_note)
select 'Reverse Pec Deck (lisätreeni)', setup, execution, mistakes, elbow_note
from exercise_guides where exercise_name = 'Reverse Pec Deck'
on conflict (exercise_name) do update set
  setup = excluded.setup, execution = excluded.execution,
  mistakes = excluded.mistakes, elbow_note = excluded.elbow_note;


