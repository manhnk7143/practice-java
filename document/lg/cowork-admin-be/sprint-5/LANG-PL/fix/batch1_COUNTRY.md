# Lô 1 — `tbl_cmn_code_lang` / `CODE_TYPE = 'COUNTRY'` (238 dòng)

> **Trạng thái (16/09):** ✅ đã chạy 14/09 — 170/170 khớp DB (đối chiếu DB 16/09 bằng hash từng dòng). 8 dòng tên tiếng Anh sẽ được lô 10 trả về `en`.

> Nhóm "copy nguyên `en` dù gốc tiếng Hàn". Tên quốc gia theo danh mục chuẩn tiếng Ba Lan.
> `CODE_DESC` của nhóm này ở bảng gốc là tiếng Anh giống `CODE_VALUE` → `desc_pl` đặt bằng `value_pl`.
> `OPT_CODE_ONE` (mã tiền tệ) không đụng tới.
> **170 dòng cần UPDATE**, 68 dòng đã đúng (tên quốc tế trùng với tiếng Ba Lan: ATG, AIA, ALB, ARM, AGO, AUT, AUS, ABW, BRB, BFA, BDI, BEN, BTN, BWA, BLZ, CHL, EST, GAB, GRD, GHA, GIB, GMB, GUM, HND, HTI, KIR, KNA, LCA, LIE, LKA, LBR, LSO, MLI, MNG, MSR, MLT, MUS, MWI, NAM, NER, NGA, NPL, NRU, NIU, OMN, PAN, PER, PAK, PCN, PLW, REU, RWA, SDN, SLE, SMR, SEN, SOM, TGO, TKL, TKM, TON, TUV, UGA, UZB, VUT, WSM, ZMB, ZWE).

## Bảng đối chiếu (chỉ các dòng thay đổi)

| CODE_ID | en | pl hiện tại | **pl mới** |
|---|---|---|---|
| `ZZ` | Country Code | Country Kod | **Kod kraju** |
| `AND` | Andorra | Andorra | **Andora** |
| `ARE` | United Arab Emirates | United Arab Emirates | **Zjednoczone Emiraty Arabskie** |
| `AFG` | Afghanistan | Afghanistan | **Afganistan** |
| `ANT` | Netherlands Antilles | Netherlands Antilles | **Antyle Holenderskie** |
| `ATA` | Antarctica | Antarctica | **Antarktyda** |
| `ARG` | Argentina | Argentina | **Argentyna** |
| `ASM` | American Samoa | American Samoa | **Samoa Amerykańskie** |
| `AZE` | Azerbaijan | Azerbaijan | **Azerbejdżan** |
| `BIH` | Bosnia and Herzegovina | Bosnia i Herzegovina | **Bośnia i Hercegowina** |
| `BGD` | Bangladesh | Bangladesh | **Bangladesz** |
| `BEL` | Belgium | Belgium | **Belgia** |
| `BGR` | Bulgaria | Bulgaria | **Bułgaria** |
| `BHR` | Bahrain | Bahrain | **Bahrajn** |
| `BMU` | Bermuda | Bermuda | **Bermudy** |
| `BRN` | Brunei Darussalam | Brunei Darussalam | **Brunei** |
| `BOL` | Bolivia | Bolivia | **Boliwia** |
| `BRA` | Brazil | Brazil | **Brazylia** |
| `BHS` | Bahamas | Bahamas | **Bahamy** |
| `BVT` | Bouvet Island | Bouvet Island | **Wyspa Bouveta** |
| `BLR` | Belarus | Belarus | **Białoruś** |
| `CAN` | Canada | Canada | **Kanada** |
| `CCK` | Cocos Island | Cocos Island | **Wyspy Kokosowe** |
| `COD` | Democratic Republic of the Congo | Democratic Republic of the Congo | **Demokratyczna Republika Konga** |
| `CAF` | Central African Republic | Central African Republic | **Republika Środkowoafrykańska** |
| `COG` | Congo(ex-Zaire) | Congo(ex-Zaire) | **Kongo** |
| `CHE` | Switzerland | Switzerland | **Szwajcaria** |
| `CIV` | Cote d'Ivoire | Cote d'Ivoire | **Wybrzeże Kości Słoniowej** |
| `COK` | Cook Islands | Cook Islands | **Wyspy Cooka** |
| `CMR` | Cameroon | Cameroon | **Kamerun** |
| `CHN` | China | China | **Chiny** |
| `COL` | Colombia | Colombia | **Kolumbia** |
| `CRI` | Costa Rica | Costa Rica | **Kostaryka** |
| `CUB` | Cuba | Cuba | **Kuba** |
| `CPV` | Cape Verde | Cape Verde | **Republika Zielonego Przylądka** |
| `CXR` | Christmas  Island | Christmas  Island | **Wyspa Bożego Narodzenia** |
| `CYP` | Cyprus | Cyprus | **Cypr** |
| `CZE` | Czech Republic | Czech Republic | **Czechy** |
| `DEU` | Germany | Germany | **Niemcy** |
| `DJI` | Djibouti | Djibouti | **Dżibuti** |
| `DNK` | Denmark | Denmark | **Dania** |
| `DMA` | Dominica | Dominica | **Dominika** |
| `DOM` | Dominican Republic | Dominican Republic | **Dominikana** |
| `DZA` | Algeria | Algeria | **Algieria** |
| `ECU` | Ecuador | Ecuador | **Ekwador** |
| `EGY` | Egypt | Egypt | **Egipt** |
| `ESH` | Western Sahara | Western Sahara | **Sahara Zachodnia** |
| `ERI` | Eritrea | Eritrea | **Erytrea** |
| `ESP` | Spain | Spain | **Hiszpania** |
| `ETH` | Ethiopia | Ethiopia | **Etiopia** |
| `FIN` | Finland | Finland | **Finlandia** |
| `FJI` | Fiji | Fiji | **Fidżi** |
| `FLK` | Falkland Islands (Malvinas) | Falkland Islands (Malvinas) | **Falklandy (Malwiny)** |
| `FSM` | Micronesia, Federated States of | Micronesia, Federated States of | **Mikronezja** |
| `FRO` | Faeroe Islands | Faeroe Islands | **Wyspy Owcze** |
| `FRA` | France | France | **Francja** |
| `GBR` | United Kingdom | United Kingdom | **Wielka Brytania** |
| `GEO` | Georgia | Georgia | **Gruzja** |
| `GUF` | French Guiana | French Guiana | **Gujana Francuska** |
| `GRL` | Greenland | Greenland | **Grenlandia** |
| `GIN` | Guinea | Guinea | **Gwinea** |
| `GLP` | Guadeloupe | Guadeloupe | **Gwadelupa** |
| `GNQ` | Equatorial Guinea | Equatorial Guinea | **Gwinea Równikowa** |
| `GRC` | Greece | Greece | **Grecja** |
| `SGS` | South georgia island | South georgia island | **Georgia Południowa i Sandwich Południowy** |
| `GTM` | Guatemala | Guatemala | **Gwatemala** |
| `GNB` | Guinea-Bissau | Guinea-Bissau | **Gwinea Bissau** |
| `GUY` | Guyana | Guyana | **Gujana** |
| `HKG` | Hong Kong | Hong Kong | **Hongkong** |
| `HMD` | Heard Island | Heard Island | **Wyspy Heard i McDonalda** |
| `HRV` | Croatia | Croatia | **Chorwacja** |
| `HUN` | Hungary | Hungary | **Węgry** |
| `IDN` | Indonesia | Indonesia | **Indonezja** |
| `IRL` | Ireland | Ireland | **Irlandia** |
| `ISR` | Israel | Israel | **Izrael** |
| `IND` | India | India | **Indie** |
| `IOT` | British Indian ocean territory | British Indian ocean territory | **Brytyjskie Terytorium Oceanu Indyjskiego** |
| `IRQ` | Iraq | Iraq | **Irak** |
| `IRN` | Iran (Islamic Republic of) | Iran (Islamic Republic of) | **Iran** |
| `ISL` | Iceland | Iceland | **Islandia** |
| `ITA` | Italy | Italy | **Włochy** |
| `JAM` | Jamaica | Jamaica | **Jamajka** |
| `JOR` | Jordan | Jordan | **Jordania** |
| `JPN` | Japan | Japan | **Japonia** |
| `KEN` | Kenya | Kenya | **Kenia** |
| `KGZ` | Kyrgyzstan | Kyrgyzstan | **Kirgistan** |
| `KHM` | Cambodia | Cambodia | **Kambodża** |
| `COM` | Comoros | Comoros | **Komory** |
| `PRK` | Democratic People's Republic of Korea | Democratic People's Republic of Korea | **Koreańska Republika Ludowo-Demokratyczna** |
| `KOR` | Republic of Korea | Republic of Korea | **Republika Korei** |
| `KWT` | Kuwait | Kuwait | **Kuwejt** |
| `CYM` | Cayman Islands | Cayman Islands | **Kajmany** |
| `KAZ` | Kazakhstan | Kazakhstan | **Kazachstan** |
| `LAO` | Lao People's Democratic Republic | Lao People's Democratic Republic | **Laos** |
| `LBN` | Lebanon | Lebanon | **Liban** |
| `LTU` | Lithuania | Lithuania | **Litwa** |
| `LUX` | Luxembourg | Luxembourg | **Luksemburg** |
| `LVA` | Latvia | Latvia | **Łotwa** |
| `LBY` | Libyan Arab Jamahiriya | Libyan Arab Jamahiriya | **Libia** |
| `MAR` | Morocco | Morocco | **Maroko** |
| `MCO` | Monaco | Monaco | **Monako** |
| `MDA` | Republic of Moldova | Republic of Moldova | **Mołdawia** |
| `MDG` | Madagascar | Madagascar | **Madagaskar** |
| `MHL` | Marshall Islands | Marshall Islands | **Wyspy Marshalla** |
| `MKD` | The former Yugoslav Republic of Macedonia | The former Yugoslav Republic of Macedonia | **Macedonia Północna** |
| `MMR` | Myanmar | Myanmar | **Mjanma** |
| `MAC` | Macao | Macao | **Makau** |
| `MNP` | Northern Mariana Islands | Northern Mariana Islands | **Mariany Północne** |
| `MTQ` | Martinique | Martinique | **Martynika** |
| `MRT` | Mauritania | Mauritania | **Mauretania** |
| `MDV` | Maldives | Maldives | **Malediwy** |
| `MEX` | Mexico | Mexico | **Meksyk** |
| `MYS` | Malaysia | Malaysia | **Malezja** |
| `MOZ` | Mozambique | Mozambique | **Mozambik** |
| `NCL` | New Caledonia | Nowe Caledonia | **Nowa Kaledonia** |
| `NFK` | Norfolk Island | Norfolk Island | **Wyspa Norfolk** |
| `NIC` | Nicaragua | Nicaragua | **Nikaragua** |
| `NLD` | Netherlands | Netherlands | **Holandia** |
| `NOR` | Norway | Norway | **Norwegia** |
| `NZL` | New Zealand | Nowe Zealand | **Nowa Zelandia** |
| `PYF` | French Polynesia | French Polynesia | **Polinezja Francuska** |
| `PNG` | Papua New Guinea | Papua Nowe Guinea | **Papua-Nowa Gwinea** |
| `PHL` | Philippines | Philippines | **Filipiny** |
| `POL` | Poland | Poland | **Polska** |
| `SPM` | Saint Pierre and Miquelon | Saint Pierre i Miquelon | **Saint-Pierre i Miquelon** |
| `PRI` | Puerto Rico | Puerto Rico | **Portoryko** |
| `PRT` | Portugal | Portugal | **Portugalia** |
| `PRY` | Paraguay | Paraguay | **Paragwaj** |
| `QAT` | Qatar | Qatar | **Katar** |
| `ROU` | Romania | Romania | **Rumunia** |
| `RUS` | Russian Federation | Russian Federation | **Federacja Rosyjska** |
| `SAU` | Saudi Arabia | Saudi Arabia | **Arabia Saudyjska** |
| `SLB` | Solomon Islands | Solomon Islands | **Wyspy Salomona** |
| `SYC` | Seychelles | Seychelles | **Seszele** |
| `SWE` | Sweden | Sweden | **Szwecja** |
| `SGP` | Singapore | Singapore | **Singapur** |
| `SHN` | Saint Helena | Saint Helena | **Wyspa Świętej Heleny** |
| `SVN` | Slovenia | Slovenia | **Słowenia** |
| `SJM` | Svalbard and Jan Mayen Islands | Svalbard i Jan Mayen Islands | **Svalbard i Jan Mayen** |
| `SVK` | Slovakia | Slovakia | **Słowacja** |
| `SUR` | Suriname | Suriname | **Surinam** |
| `STP` | Sao Tome and Principe | Sao Tome i Principe | **Wyspy Świętego Tomasza i Książęca** |
| `SLV` | El Salvador | El Salvador | **Salwador** |
| `SYR` | Syrian Arab Republic | Syrian Arab Republic | **Syria** |
| `SWZ` | Swaziland | Swaziland | **Suazi** |
| `TCA` | Turks and Caicos Islands | Turks i Caicos Islands | **Turks i Caicos** |
| `TCD` | Chad | Chad | **Czad** |
| `ATF` | French southern territories | French southern territories | **Francuskie Terytoria Południowe** |
| `THA` | Thailand | Thailand | **Tajlandia** |
| `TJK` | Tajikistan | Tajikistan | **Tadżykistan** |
| `TUN` | Tunisia | Tunisia | **Tunezja** |
| `TMP` | East Timor | East Timor | **Timor Wschodni** |
| `TUR` | Turkey | Turkey | **Turcja** |
| `TTO` | Trinidad and Tobago | Trinidad i Tobago | **Trynidad i Tobago** |
| `TWN` | Taiwan | Taiwan | **Tajwan** |
| `TZA` | United Republic of Tanzania | United Republic of Tanzania | **Tanzania** |
| `UKR` | Ukraine | Ukraine | **Ukraina** |
| `UMI` | United States Minor Outlying Islands | United States Minor Outlying Islands | **Dalekie Wyspy Mniejsze Stanów Zjednoczonych** |
| `USA` | United States | United States | **Stany Zjednoczone** |
| `URY` | Uruguay | Uruguay | **Urugwaj** |
| `VAT` | Holy See(Vatican city state) | Holy See(Vatican city state) | **Watykan** |
| `VCT` | Saint Vincent and the Grenadines | Saint Vincent i the Grenadines | **Saint Vincent i Grenadyny** |
| `VEN` | Venezuela | Venezuela | **Wenezuela** |
| `VGB` | British Virgin Islands | British Virgin Islands | **Brytyjskie Wyspy Dziewicze** |
| `VIR` | United States Virgin Islands | United States Virgin Islands | **Wyspy Dziewicze Stanów Zjednoczonych** |
| `VNM` | Viet Nam | Viet Nam | **Wietnam** |
| `WLF` | Wallis and Futuna Islands | Wallis i Futuna Islands | **Wallis i Futuna** |
| `YEM` | Yemen | Yemen | **Jemen** |
| `MYT` | Mayotte | Mayotte | **Majotta** |
| `ZAF` | South Africa | South Africa | **Republika Południowej Afryki** |

## Lệnh UPDATE (170 dòng)

```sql
SET NAMES utf8mb4;

UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod kraju', CODE_DESC = 'Kod kraju', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Andora', CODE_DESC = 'Andora', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'AND' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zjednoczone Emiraty Arabskie', CODE_DESC = 'Zjednoczone Emiraty Arabskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ARE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Afganistan', CODE_DESC = 'Afganistan', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'AFG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Antyle Holenderskie', CODE_DESC = 'Antyle Holenderskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ANT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Antarktyda', CODE_DESC = 'Antarktyda', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ATA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Argentyna', CODE_DESC = 'Argentyna', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ARG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Samoa Amerykańskie', CODE_DESC = 'Samoa Amerykańskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ASM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Azerbejdżan', CODE_DESC = 'Azerbejdżan', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'AZE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bośnia i Hercegowina', CODE_DESC = 'Bośnia i Hercegowina', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BIH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bangladesz', CODE_DESC = 'Bangladesz', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BGD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Belgia', CODE_DESC = 'Belgia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bułgaria', CODE_DESC = 'Bułgaria', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BGR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bahrajn', CODE_DESC = 'Bahrajn', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BHR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bermudy', CODE_DESC = 'Bermudy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BMU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brunei', CODE_DESC = 'Brunei', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BRN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Boliwia', CODE_DESC = 'Boliwia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BOL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brazylia', CODE_DESC = 'Brazylia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BRA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bahamy', CODE_DESC = 'Bahamy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BHS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspa Bouveta', CODE_DESC = 'Wyspa Bouveta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BVT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Białoruś', CODE_DESC = 'Białoruś', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'BLR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kanada', CODE_DESC = 'Kanada', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CAN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspy Kokosowe', CODE_DESC = 'Wyspy Kokosowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CCK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Demokratyczna Republika Konga', CODE_DESC = 'Demokratyczna Republika Konga', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'COD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Republika Środkowoafrykańska', CODE_DESC = 'Republika Środkowoafrykańska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CAF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kongo', CODE_DESC = 'Kongo', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'COG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szwajcaria', CODE_DESC = 'Szwajcaria', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CHE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wybrzeże Kości Słoniowej', CODE_DESC = 'Wybrzeże Kości Słoniowej', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CIV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspy Cooka', CODE_DESC = 'Wyspy Cooka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'COK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kamerun', CODE_DESC = 'Kamerun', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CMR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Chiny', CODE_DESC = 'Chiny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CHN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kolumbia', CODE_DESC = 'Kolumbia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'COL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kostaryka', CODE_DESC = 'Kostaryka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CRI' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kuba', CODE_DESC = 'Kuba', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CUB' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Republika Zielonego Przylądka', CODE_DESC = 'Republika Zielonego Przylądka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CPV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspa Bożego Narodzenia', CODE_DESC = 'Wyspa Bożego Narodzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CXR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Cypr', CODE_DESC = 'Cypr', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CYP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Czechy', CODE_DESC = 'Czechy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CZE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niemcy', CODE_DESC = 'Niemcy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'DEU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dżibuti', CODE_DESC = 'Dżibuti', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'DJI' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dania', CODE_DESC = 'Dania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'DNK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dominika', CODE_DESC = 'Dominika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'DMA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dominikana', CODE_DESC = 'Dominikana', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'DOM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Algieria', CODE_DESC = 'Algieria', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'DZA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ekwador', CODE_DESC = 'Ekwador', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ECU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Egipt', CODE_DESC = 'Egipt', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'EGY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sahara Zachodnia', CODE_DESC = 'Sahara Zachodnia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ESH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Erytrea', CODE_DESC = 'Erytrea', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ERI' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Hiszpania', CODE_DESC = 'Hiszpania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ESP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Etiopia', CODE_DESC = 'Etiopia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ETH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Finlandia', CODE_DESC = 'Finlandia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'FIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Fidżi', CODE_DESC = 'Fidżi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'FJI' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Falklandy (Malwiny)', CODE_DESC = 'Falklandy (Malwiny)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'FLK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Mikronezja', CODE_DESC = 'Mikronezja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'FSM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspy Owcze', CODE_DESC = 'Wyspy Owcze', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'FRO' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Francja', CODE_DESC = 'Francja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'FRA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wielka Brytania', CODE_DESC = 'Wielka Brytania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GBR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gruzja', CODE_DESC = 'Gruzja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GEO' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gujana Francuska', CODE_DESC = 'Gujana Francuska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GUF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Grenlandia', CODE_DESC = 'Grenlandia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GRL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gwinea', CODE_DESC = 'Gwinea', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gwadelupa', CODE_DESC = 'Gwadelupa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GLP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gwinea Równikowa', CODE_DESC = 'Gwinea Równikowa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GNQ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Grecja', CODE_DESC = 'Grecja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GRC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Georgia Południowa i Sandwich Południowy', CODE_DESC = 'Georgia Południowa i Sandwich Południowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SGS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gwatemala', CODE_DESC = 'Gwatemala', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GTM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gwinea Bissau', CODE_DESC = 'Gwinea Bissau', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GNB' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gujana', CODE_DESC = 'Gujana', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'GUY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Hongkong', CODE_DESC = 'Hongkong', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'HKG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspy Heard i McDonalda', CODE_DESC = 'Wyspy Heard i McDonalda', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'HMD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Chorwacja', CODE_DESC = 'Chorwacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'HRV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Węgry', CODE_DESC = 'Węgry', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'HUN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Indonezja', CODE_DESC = 'Indonezja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'IDN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Irlandia', CODE_DESC = 'Irlandia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'IRL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Izrael', CODE_DESC = 'Izrael', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ISR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Indie', CODE_DESC = 'Indie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'IND' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brytyjskie Terytorium Oceanu Indyjskiego', CODE_DESC = 'Brytyjskie Terytorium Oceanu Indyjskiego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'IOT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Irak', CODE_DESC = 'Irak', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'IRQ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Iran', CODE_DESC = 'Iran', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'IRN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Islandia', CODE_DESC = 'Islandia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ISL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Włochy', CODE_DESC = 'Włochy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ITA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Jamajka', CODE_DESC = 'Jamajka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'JAM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Jordania', CODE_DESC = 'Jordania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'JOR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Japonia', CODE_DESC = 'Japonia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'JPN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kenia', CODE_DESC = 'Kenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'KEN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kirgistan', CODE_DESC = 'Kirgistan', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'KGZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kambodża', CODE_DESC = 'Kambodża', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'KHM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Komory', CODE_DESC = 'Komory', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'COM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Koreańska Republika Ludowo-Demokratyczna', CODE_DESC = 'Koreańska Republika Ludowo-Demokratyczna', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'PRK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Republika Korei', CODE_DESC = 'Republika Korei', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'KOR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kuwejt', CODE_DESC = 'Kuwejt', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'KWT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kajmany', CODE_DESC = 'Kajmany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'CYM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kazachstan', CODE_DESC = 'Kazachstan', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'KAZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Laos', CODE_DESC = 'Laos', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'LAO' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Liban', CODE_DESC = 'Liban', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'LBN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Litwa', CODE_DESC = 'Litwa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'LTU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Luksemburg', CODE_DESC = 'Luksemburg', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'LUX' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Łotwa', CODE_DESC = 'Łotwa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'LVA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Libia', CODE_DESC = 'Libia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'LBY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Maroko', CODE_DESC = 'Maroko', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MAR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Monako', CODE_DESC = 'Monako', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MCO' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Mołdawia', CODE_DESC = 'Mołdawia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MDA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Madagaskar', CODE_DESC = 'Madagaskar', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MDG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspy Marshalla', CODE_DESC = 'Wyspy Marshalla', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MHL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Macedonia Północna', CODE_DESC = 'Macedonia Północna', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MKD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Mjanma', CODE_DESC = 'Mjanma', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MMR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Makau', CODE_DESC = 'Makau', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MAC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Mariany Północne', CODE_DESC = 'Mariany Północne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MNP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Martynika', CODE_DESC = 'Martynika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MTQ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Mauretania', CODE_DESC = 'Mauretania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MRT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Malediwy', CODE_DESC = 'Malediwy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MDV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Meksyk', CODE_DESC = 'Meksyk', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MEX' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Malezja', CODE_DESC = 'Malezja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MYS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Mozambik', CODE_DESC = 'Mozambik', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MOZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nowa Kaledonia', CODE_DESC = 'Nowa Kaledonia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'NCL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspa Norfolk', CODE_DESC = 'Wyspa Norfolk', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'NFK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nikaragua', CODE_DESC = 'Nikaragua', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'NIC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Holandia', CODE_DESC = 'Holandia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'NLD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Norwegia', CODE_DESC = 'Norwegia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'NOR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nowa Zelandia', CODE_DESC = 'Nowa Zelandia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'NZL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Polinezja Francuska', CODE_DESC = 'Polinezja Francuska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'PYF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Papua-Nowa Gwinea', CODE_DESC = 'Papua-Nowa Gwinea', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'PNG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Filipiny', CODE_DESC = 'Filipiny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'PHL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Polska', CODE_DESC = 'Polska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'POL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Saint-Pierre i Miquelon', CODE_DESC = 'Saint-Pierre i Miquelon', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SPM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Portoryko', CODE_DESC = 'Portoryko', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'PRI' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Portugalia', CODE_DESC = 'Portugalia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'PRT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Paragwaj', CODE_DESC = 'Paragwaj', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'PRY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Katar', CODE_DESC = 'Katar', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'QAT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rumunia', CODE_DESC = 'Rumunia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ROU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Federacja Rosyjska', CODE_DESC = 'Federacja Rosyjska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'RUS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Arabia Saudyjska', CODE_DESC = 'Arabia Saudyjska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SAU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspy Salomona', CODE_DESC = 'Wyspy Salomona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SLB' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Seszele', CODE_DESC = 'Seszele', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SYC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Szwecja', CODE_DESC = 'Szwecja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SWE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Singapur', CODE_DESC = 'Singapur', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SGP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspa Świętej Heleny', CODE_DESC = 'Wyspa Świętej Heleny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SHN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Słowenia', CODE_DESC = 'Słowenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SVN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Svalbard i Jan Mayen', CODE_DESC = 'Svalbard i Jan Mayen', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SJM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Słowacja', CODE_DESC = 'Słowacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SVK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Surinam', CODE_DESC = 'Surinam', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SUR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspy Świętego Tomasza i Książęca', CODE_DESC = 'Wyspy Świętego Tomasza i Książęca', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'STP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Salwador', CODE_DESC = 'Salwador', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SLV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Syria', CODE_DESC = 'Syria', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SYR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Suazi', CODE_DESC = 'Suazi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'SWZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Turks i Caicos', CODE_DESC = 'Turks i Caicos', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TCA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Czad', CODE_DESC = 'Czad', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TCD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Francuskie Terytoria Południowe', CODE_DESC = 'Francuskie Terytoria Południowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ATF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tajlandia', CODE_DESC = 'Tajlandia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'THA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tadżykistan', CODE_DESC = 'Tadżykistan', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TJK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tunezja', CODE_DESC = 'Tunezja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TUN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Timor Wschodni', CODE_DESC = 'Timor Wschodni', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TMP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Turcja', CODE_DESC = 'Turcja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TUR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Trynidad i Tobago', CODE_DESC = 'Trynidad i Tobago', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TTO' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tajwan', CODE_DESC = 'Tajwan', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TWN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tanzania', CODE_DESC = 'Tanzania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'TZA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ukraina', CODE_DESC = 'Ukraina', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'UKR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dalekie Wyspy Mniejsze Stanów Zjednoczonych', CODE_DESC = 'Dalekie Wyspy Mniejsze Stanów Zjednoczonych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'UMI' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Stany Zjednoczone', CODE_DESC = 'Stany Zjednoczone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'USA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Urugwaj', CODE_DESC = 'Urugwaj', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'URY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Watykan', CODE_DESC = 'Watykan', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'VAT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Saint Vincent i Grenadyny', CODE_DESC = 'Saint Vincent i Grenadyny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'VCT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wenezuela', CODE_DESC = 'Wenezuela', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'VEN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brytyjskie Wyspy Dziewicze', CODE_DESC = 'Brytyjskie Wyspy Dziewicze', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'VGB' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyspy Dziewicze Stanów Zjednoczonych', CODE_DESC = 'Wyspy Dziewicze Stanów Zjednoczonych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'VIR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wietnam', CODE_DESC = 'Wietnam', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'VNM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wallis i Futuna', CODE_DESC = 'Wallis i Futuna', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'WLF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Jemen', CODE_DESC = 'Jemen', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'YEM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Majotta', CODE_DESC = 'Majotta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'MYT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Republika Południowej Afryki', CODE_DESC = 'Republika Południowej Afryki', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COUNTRY' AND CODE_ID = 'ZAF' AND LANG = 'pl';
```
