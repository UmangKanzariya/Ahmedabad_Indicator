import '../core/constants.dart';
import '../models/stop_model.dart';
import '../models/route_model.dart';

class InitialData {
  // 1. METRO STATIONS (Ahmedabad Metro GMRC - Phase 1)
  static final List<StopModel> metroStations = [
    // Blue Line (East - West Corridor: Thaltej Gam ⇄ Vastral Gam)
    const StopModel(id: 'm_thaltej_gam', name: 'Thaltej Gam', gujaratiName: 'થલતેજ ગામ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.05040, longitude: 72.50780),
    const StopModel(id: 'm_thaltej', name: 'Thaltej', gujaratiName: 'થલતેજ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.04980, longitude: 72.51673),
    const StopModel(id: 'm_doordarshan', name: 'Doordarshan Kendra', gujaratiName: 'દૂરદર્શન કેન્દ્ર', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.04818, longitude: 72.52449),
    const StopModel(id: 'm_gurukul', name: 'Gurukul Road', gujaratiName: 'ગુરુકુળ રોડ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.04588, longitude: 72.53493),
    const StopModel(id: 'm_gu_univ', name: 'Gujarat University', gujaratiName: 'ગુજરાત યુનિવર્સિટી', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.04486, longitude: 72.54361),
    const StopModel(id: 'm_commerce_six', name: 'Commerce Six Road', gujaratiName: 'કોમર્સ છ રસ્તા', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.04070, longitude: 72.55302),
    const StopModel(id: 'm_stadium', name: 'SP Stadium', gujaratiName: 'એસપી સ્ટેડિયમ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.03987, longitude: 72.56164),
    const StopModel(id: 'm_old_high_court', name: 'Old High Court', gujaratiName: 'ઓલ્ડ હાઈકોર્ટ', transitType: TransitType.metro, lineName: 'Interchange (Blue & Red)', isInterchange: true, latitude: 23.03733, longitude: 72.56704),
    const StopModel(id: 'm_sabarmati_river', name: 'Sabarmati Riverfront', gujaratiName: 'સાબરમતી રિવરફ્રન્ટ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.03830, longitude: 72.57420),
    const StopModel(id: 'm_shahpur', name: 'Shahpur', gujaratiName: 'શાહપુર', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.03920, longitude: 72.58124),
    const StopModel(id: 'm_gheekanta', name: 'Gheekanta', gujaratiName: 'ઘીકાંટા', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.02860, longitude: 72.58683),
    const StopModel(id: 'm_kalupur', name: 'Kalupur Railway Station (Metro)', gujaratiName: 'કાલુપુર રેલ્વે સ્ટેશન (મેટ્રો)', transitType: TransitType.metro, lineName: 'Blue Line', isInterchange: true, latitude: 23.02512, longitude: 72.60305),
    const StopModel(id: 'm_kankaria_east', name: 'Kankaria East', gujaratiName: 'કાંકરિયા પૂર્વ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.01520, longitude: 72.60442),
    const StopModel(id: 'm_apparel_park', name: 'Apparel Park', gujaratiName: 'એપરલ પાર્ક', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.01069, longitude: 72.61807),
    const StopModel(id: 'm_amraiwadi', name: 'Amraiwadi', gujaratiName: 'અમરાઈવાડી', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.00778, longitude: 72.62880),
    const StopModel(id: 'm_rabari_colony', name: 'Rabari Colony', gujaratiName: 'રબારી કોલોની', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.00554, longitude: 72.63547),
    const StopModel(id: 'm_vastral', name: 'Vastral', gujaratiName: 'વસ્ત્રાલ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 23.00360, longitude: 72.64761),
    const StopModel(id: 'm_nirant_cross', name: 'Nirant Cross Road', gujaratiName: 'નિરાંત ક્રોસ રોડ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 22.99982, longitude: 72.65892),
    const StopModel(id: 'm_vastral_gam', name: 'Vastral Gam', gujaratiName: 'વસ્ત્રાલ ગામ', transitType: TransitType.metro, lineName: 'Blue Line', latitude: 22.99724, longitude: 72.66766),

    // Red Line (North - South Corridor: APMC Vasna ⇄ Motera Stadium)
    const StopModel(id: 'm_apmc', name: 'APMC Vasna', gujaratiName: 'એપીએમસી વાસણા', transitType: TransitType.metro, lineName: 'Red Line', latitude: 22.99773, longitude: 72.53725),
    const StopModel(id: 'm_jivraj_park', name: 'Jivraj Park', gujaratiName: 'જીવરાજ પાર્ક', transitType: TransitType.metro, lineName: 'Red Line', latitude: 23.00551, longitude: 72.53357),
    const StopModel(id: 'm_rajiv_nagar', name: 'Rajiv Nagar', gujaratiName: 'રાજીવ નગર', transitType: TransitType.metro, lineName: 'Red Line', latitude: 23.00973, longitude: 72.53686),
    const StopModel(id: 'm_shreyas', name: 'Shreyas', gujaratiName: 'શ્રેયસ', transitType: TransitType.metro, lineName: 'Red Line', latitude: 23.01364, longitude: 72.54944),
    const StopModel(id: 'm_paldi', name: 'Paldi (Metro)', gujaratiName: 'પાલડી (મેટ્રો)', transitType: TransitType.metro, lineName: 'Red Line', isInterchange: true, latitude: 23.01846, longitude: 72.56216),
    const StopModel(id: 'm_gandhigram', name: 'Gandhigram', gujaratiName: 'ગાંધીગ્રામ', transitType: TransitType.metro, lineName: 'Red Line', latitude: 23.02667, longitude: 72.56890),
    const StopModel(id: 'm_usmanpura', name: 'Usmanpura', gujaratiName: 'ઉસ્માનપુરા', transitType: TransitType.metro, lineName: 'Red Line', latitude: 23.04600, longitude: 72.56498),
    const StopModel(id: 'm_vijay_nagar', name: 'Vijay Nagar', gujaratiName: 'વિજય નગર', transitType: TransitType.metro, lineName: 'Red Line', latitude: 23.05618, longitude: 72.56239),
    const StopModel(id: 'm_vadaj_metro', name: 'Vadaj (Metro)', gujaratiName: 'વાડજ (મેટ્રો)', transitType: TransitType.metro, lineName: 'Red Line', isInterchange: true, latitude: 23.06766, longitude: 72.56580),
    const StopModel(id: 'm_ranip_metro', name: 'Ranip (Metro)', gujaratiName: 'રાણીપ (મેટ્રો)', transitType: TransitType.metro, lineName: 'Red Line', isInterchange: true, latitude: 23.06772, longitude: 72.57412),
    const StopModel(id: 'm_sabarmati_rly', name: 'Sabarmati Railway Station (Metro)', gujaratiName: 'સાબરમતી રેલ્વે સ્ટેશન', transitType: TransitType.metro, lineName: 'Red Line', isInterchange: true, latitude: 23.07145, longitude: 72.58723),
    const StopModel(id: 'm_aec', name: 'AEC Ground', gujaratiName: 'એઈસી ગ્રાઉન્ડ', transitType: TransitType.metro, lineName: 'Red Line', latitude: 23.07511, longitude: 72.59321),
    const StopModel(id: 'm_sabarmati', name: 'Sabarmati', gujaratiName: 'સાબરમતી', transitType: TransitType.metro, lineName: 'Red Line', latitude: 23.08566, longitude: 72.59227),
    const StopModel(id: 'm_motera', name: 'Motera Stadium (Narendra Modi Stadium)', gujaratiName: 'મોટેરા સ્ટેડિયમ', transitType: TransitType.metro, lineName: 'Red Line', isInterchange: true, latitude: 23.09658, longitude: 72.59661),

    // Phase 2 Yellow Line (Motera Stadium ⇄ Mahatma Mandir Gandhinagar)
    const StopModel(id: 'm_koteshwar', name: 'Koteshwar Road', gujaratiName: 'કોટેશ્વર રોડ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.10595, longitude: 72.60091),
    const StopModel(id: 'm_vishwakarma', name: 'Vishwakarma College', gujaratiName: 'વિશ્વકર્મા કોલેજ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.11447, longitude: 72.60613),
    const StopModel(id: 'm_tapovan', name: 'Tapovan Circle', gujaratiName: 'તપોવન સર્કલ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', isInterchange: true, latitude: 23.12013, longitude: 72.61324),
    const StopModel(id: 'm_narmada_canal', name: 'Narmada Canal', gujaratiName: 'નર્મદા કેનાલ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.12516, longitude: 72.61957),
    const StopModel(id: 'm_koba_circle', name: 'Koba Circle', gujaratiName: 'કોબા સર્કલ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.13226, longitude: 72.62849),
    const StopModel(id: 'm_juna_koba', name: 'Juna Koba', gujaratiName: 'જુના કોબા', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.14182, longitude: 72.63361),
    const StopModel(id: 'm_koba_gam', name: 'Koba Gam', gujaratiName: 'કોબા ગામ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.14655, longitude: 72.64120),
    const StopModel(id: 'm_gnlu', name: 'GNLU (Law University)', gujaratiName: 'જીએનએલયુ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', isInterchange: true, latitude: 23.15432, longitude: 72.64746),
    const StopModel(id: 'm_raysan', name: 'Raysan', gujaratiName: 'રાયસણ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.16380, longitude: 72.63909),
    const StopModel(id: 'm_randesan', name: 'Randesan', gujaratiName: 'રાંદેસણ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.17913, longitude: 72.64737),
    const StopModel(id: 'm_dholakuva', name: 'Dholakuva Circle', gujaratiName: 'ધોળાકુવા સર્કલ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.18595, longitude: 72.64340),
    const StopModel(id: 'm_infocity', name: 'Infocity Gandhinagar', gujaratiName: 'ઇન્ફોસિટી ગાંધીનગર', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.19677, longitude: 72.63265),
    const StopModel(id: 'm_sector_1', name: 'Sector-1 Gandhinagar', gujaratiName: 'સેક્ટર-૧ ગાંધીનગર', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.19990, longitude: 72.64460),
    const StopModel(id: 'm_sector_10a', name: 'Sector-10A', gujaratiName: 'સેક્ટર-૧૦એ', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.21366, longitude: 72.65344),
    const StopModel(id: 'm_sachivalaya', name: 'Sachivalaya (Secretariat)', gujaratiName: 'સચિવાલય', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.21507, longitude: 72.65875),
    const StopModel(id: 'm_akshardham', name: 'Akshardham Gandhinagar', gujaratiName: 'અક્ષરધામ ગાંધીનગર', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.22368, longitude: 72.66418),
    const StopModel(id: 'm_juna_sachivalaya', name: 'Juna Sachivalaya', gujaratiName: 'જુના સચિવાલય', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.22893, longitude: 72.65942),
    const StopModel(id: 'm_sector_16', name: 'Sector-16', gujaratiName: 'સેક્ટર-૧૬', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.23388, longitude: 72.65017),
    const StopModel(id: 'm_sector_24', name: 'Sector-24', gujaratiName: 'સેક્ટર-૨૪', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.23851, longitude: 72.64148),
    const StopModel(id: 'm_mahatma_mandir', name: 'Mahatma Mandir', gujaratiName: 'મહાત્મા મંદિર', transitType: TransitType.metro, lineName: 'Phase 2 (Yellow Line)', latitude: 23.23394, longitude: 72.63387),

    // GIFT City Branch Line (GNLU ⇄ GIFT City)
    const StopModel(id: 'm_pdpu', name: 'PDEU / PDPU Energy Univ', gujaratiName: 'પીડીઈયુ ઊર્જા યુનિવર્સિટી', transitType: TransitType.metro, lineName: 'GIFT City Branch', latitude: 23.15580, longitude: 72.66650),
    const StopModel(id: 'm_gift_city', name: 'GIFT City', gujaratiName: 'ગિફ્ટ સિટી', transitType: TransitType.metro, lineName: 'GIFT City Branch', isInterchange: true, latitude: 23.15336, longitude: 72.68555),
  ];

  // 2. BRTS STATIONS (Janmarg Dedicated Corridor Network)
  static final List<StopModel> brtsStations = [
    // 132-Ft Ring Road West
    const StopModel(id: 'b_rto', name: 'RTO Circle (BRTS)', gujaratiName: 'આરટીઓ સર્કલ (બીઆરટીએસ)', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_ranip', name: 'Ranip Cross Road (BRTS)', gujaratiName: 'રાણીપ ક્રોસ રોડ', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_bhavsar', name: 'Bhavsar Hostel', gujaratiName: 'ભાવસાર હોસ્ટેલ', transitType: TransitType.brts),
    const StopModel(id: 'b_akhbarnagar', name: 'Akhbarnagar', gujaratiName: 'અખબારનગર', transitType: TransitType.brts),
    const StopModel(id: 'b_pragatinagar', name: 'Pragatinagar', gujaratiName: 'પ્રગતિનગર', transitType: TransitType.brts),
    const StopModel(id: 'b_shastrinagar', name: 'Shastrinagar', gujaratiName: 'શાસ્ત્રીનગર', transitType: TransitType.brts),
    const StopModel(id: 'b_jaymangal', name: 'Jaymangal', gujaratiName: 'જયમંગલ', transitType: TransitType.brts),
    const StopModel(id: 'b_sola_cross', name: 'Sola Cross Road', gujaratiName: 'સોલા ક્રોસ રોડ', transitType: TransitType.brts),
    const StopModel(id: 'b_valinath', name: 'Valinath Chowk', gujaratiName: 'વાળીનાથ ચોક', transitType: TransitType.brts),
    const StopModel(id: 'b_memnagar', name: 'Memnagar', gujaratiName: 'મેમનગર', transitType: TransitType.brts),
    const StopModel(id: 'b_univ_brts', name: 'Gujarat University (BRTS)', gujaratiName: 'ગુજરાત યુનિવર્સિટી (બીઆરટીએસ)', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_panjrapole', name: 'Panjrapole Cross Road', gujaratiName: 'પાંજરાપોળ ક્રોસ રોડ', transitType: TransitType.brts),
    const StopModel(id: 'b_gulbai_tekra', name: 'Gulbai Tekra Approach', gujaratiName: 'ગુલબાઈ ટેકરા', transitType: TransitType.brts),
    const StopModel(id: 'b_blind_people', name: 'Blind People Association', gujaratiName: 'અંધજન મંડળ', transitType: TransitType.brts),
    const StopModel(id: 'b_vastrapur_xing', name: 'Vastrapur Cross Road', gujaratiName: 'વસ્ત્રાપુર ક્રોસ રોડ', transitType: TransitType.brts),
    const StopModel(id: 'b_nehrunagar', name: 'Nehrunagar (BRTS)', gujaratiName: 'નેહરુનગર', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_shivranjani', name: 'Shivranjani (BRTS)', gujaratiName: 'શિવરંજની (બીઆરટીએસ)', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_jhansi_ki_rani', name: 'Jhansi Ki Rani Statue', gujaratiName: 'ઝાંસી કી રાની', transitType: TransitType.brts),

    // ISKCON & Bopal / Ghuma Corridors
    const StopModel(id: 'b_himmatlal_park', name: 'Himmatlal Park', gujaratiName: 'હિંમતલાલ પાર્ક', transitType: TransitType.brts),
    const StopModel(id: 'b_keshavnagar', name: 'Keshavnagar', gujaratiName: 'કેશવનગર', transitType: TransitType.brts),
    const StopModel(id: 'b_iskcon', name: 'ISKCON Cross Road (BRTS)', gujaratiName: 'ઇસ્કોન ક્રોસ રોડ', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_ambli_gam', name: 'Ambli Gam (BRTS)', gujaratiName: 'આંબલી ગામ', transitType: TransitType.brts),
    const StopModel(id: 'b_bopal_approach', name: 'Bopal Approach', gujaratiName: 'બોપલ એપ્રોચ', transitType: TransitType.brts),
    const StopModel(id: 'b_ghuma_gam', name: 'Ghuma Gam (BRTS)', gujaratiName: 'ઘુમા ગામ', transitType: TransitType.brts),
    const StopModel(id: 'b_south_bopal', name: 'South Bopal (BRTS)', gujaratiName: 'સાઉથ બોપલ', transitType: TransitType.brts),

    // South & Vasna / Danilimda Corridors
    const StopModel(id: 'b_manekbaug', name: 'Manekbaug', gujaratiName: 'માણેકબાગ', transitType: TransitType.brts),
    const StopModel(id: 'b_dharnidhar', name: 'Dharnidhar Derasar', gujaratiName: 'ધરણીધર દેરાસર', transitType: TransitType.brts),
    const StopModel(id: 'b_anjali', name: 'Anjali Cinema (Vasna)', gujaratiName: 'અંજલી સિનેમા (વાસણા)', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_chandranagar', name: 'Chandranagar', gujaratiName: 'ચંદ્રનગર', transitType: TransitType.brts),
    const StopModel(id: 'b_danilimda', name: 'Danilimda Cross Road', gujaratiName: 'દાણીલીમડા ક્રોસ રોડ', transitType: TransitType.brts),
    const StopModel(id: 'b_chhotalal', name: 'Chhotalal ni Chali', gujaratiName: 'છોટાલાલ ની ચાલી', transitType: TransitType.brts),
    const StopModel(id: 'b_khodiyarnagar', name: 'Khodiyar Nagar (BRTS)', gujaratiName: 'ખોડિયાર નગર', transitType: TransitType.brts),
    const StopModel(id: 'b_ctm', name: 'CTM Cross Road (BRTS)', gujaratiName: 'સીટીએમ ક્રોસ રોડ', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_rabari_colony', name: 'Rabari Colony (BRTS)', gujaratiName: 'રબારી કોલોની (બીઆરટીએસ)', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_soni_chali', name: 'Soni ni Chali (BRTS)', gujaratiName: 'સોની ની ચાલી', transitType: TransitType.brts, isInterchange: true),

    // East / Odhav & Naroda Corridors
    const StopModel(id: 'b_odhav_fire', name: 'Odhav Fire Station', gujaratiName: 'ઓઢવ ફાયર સ્ટેશન', transitType: TransitType.brts),
    const StopModel(id: 'b_odhav_ring', name: 'Odhav Ring Road', gujaratiName: 'ઓઢવ રીંગ રોડ', transitType: TransitType.brts),
    const StopModel(id: 'b_naroda_cross', name: 'Naroda Cross Road (BRTS)', gujaratiName: 'નરોડા ક્રોસ રોડ', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_naroda_patiya', name: 'Naroda Patiya', gujaratiName: 'નરોડા પાટિયા', transitType: TransitType.brts),
    const StopModel(id: 'b_bethak', name: 'Bethak Naroda', gujaratiName: 'બેઠક નરોડા', transitType: TransitType.brts),

    // Central & Terminus Hubs
    const StopModel(id: 'b_old_high_court', name: 'Old High Court (BRTS/Town Hall)', gujaratiName: 'ઓલ્ડ હાઈકોર્ટ / ટાઉન હોલ', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_geeta_mandir', name: 'Geeta Mandir Bus Stand (BRTS)', gujaratiName: 'ગીતા મંદિર બસ સ્ટેન્ડ', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_kalupur', name: 'Kalupur Railway Station (BRTS)', gujaratiName: 'કાલુપુર રેલ્વે સ્ટેશન (બીઆરટીએસ)', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_sarangpur', name: 'Sarangpur Darwaja', gujaratiName: 'સારંગપુર દરવાજા', transitType: TransitType.brts),
    const StopModel(id: 'b_astodia', name: 'Astodia Darwaja', gujaratiName: 'આસ્ટોડિયા દરવાજા', transitType: TransitType.brts),
    const StopModel(id: 'b_kankaria_telav', name: 'Kankaria Lake (BRTS)', gujaratiName: 'કાંકરિયા તળાવ', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_maninagar', name: 'Maninagar Railway Station (BRTS)', gujaratiName: 'મણિનગર રેલ્વે સ્ટેશન (બીઆરટીએસ)', transitType: TransitType.brts, isInterchange: true),

    // North Extension / Chandkheda / Zundal
    const StopModel(id: 'b_chandkheda', name: 'Chandkheda (BRTS)', gujaratiName: 'ચાંદખેડા (બીઆરટીએસ)', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_visat_junction', name: 'Visat Gandhinagar Junction', gujaratiName: 'વિસત ગાંધીનગર જંકશન', transitType: TransitType.brts),
    const StopModel(id: 'b_sabarmati_power', name: 'Sabarmati Powerhouse (BRTS)', gujaratiName: 'સાબરમતી પાવરહાઉસ', transitType: TransitType.brts),
    const StopModel(id: 'b_tapovan', name: 'Tapovan Circle', gujaratiName: 'તપોવન સર્કલ', transitType: TransitType.brts),
    const StopModel(id: 'b_zundal_circle', name: 'Zundal Circle (BRTS)', gujaratiName: 'ઝુંડાલ સર્કલ', transitType: TransitType.brts),

    // Sarkhej Corridor
    const StopModel(id: 'b_sarkhej_roza', name: 'Sarkhej Roza (BRTS)', gujaratiName: 'સરખેજ રોઝા (બીઆરટીએસ)', transitType: TransitType.brts, isInterchange: true),
    const StopModel(id: 'b_sarkhej_sanand', name: 'Sarkhej Sanand Cross Road', gujaratiName: 'સરખેજ સાણંદ ક્રોસ રોડ', transitType: TransitType.brts),
  ];

  // 3. AMTS BUS STOPS (City Local & Feeder Network)
  static final List<StopModel> amtsStations = [
    const StopModel(id: 'a_lal_darwaja', name: 'Lal Darwaja Terminus (AMTS)', gujaratiName: 'લાલ દરવાજા ટર્મિનસ', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_kalupur', name: 'Kalupur Terminus (AMTS)', gujaratiName: 'કાલુપુર ટર્મિનસ', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_wadaj', name: 'Wadaj Terminus (AMTS)', gujaratiName: 'વાડજ ટર્મિનસ', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_paldi', name: 'Paldi Cross Road (AMTS)', gujaratiName: 'પાલડી ક્રોસ રોડ', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_nehrunagar', name: 'Nehrunagar (AMTS)', gujaratiName: 'નેહરુનગર (એએમટીએસ)', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_shivranjani', name: 'Shivranjani (AMTS)', gujaratiName: 'શિવરંજની (એએમટીએસ)', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_iskcon', name: 'ISKCON (AMTS)', gujaratiName: 'ઇસ્કોન (એએમટીએસ)', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_bopal', name: 'Bopal Gam (AMTS)', gujaratiName: 'બોપલ ગામ', transitType: TransitType.amts),
    const StopModel(id: 'a_ghuma', name: 'Ghuma Gam (AMTS)', gujaratiName: 'ઘુમા ગામ (એએમટીએસ)', transitType: TransitType.amts),
    const StopModel(id: 'a_chandkheda', name: 'Chandkheda (AMTS)', gujaratiName: 'ચાંદખેડા', transitType: TransitType.amts),
    const StopModel(id: 'a_rto', name: 'RTO Circle (AMTS)', gujaratiName: 'આરટીઓ સર્કલ (એએમટીએસ)', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_sabarmati', name: 'Sabarmati Powerhouse (AMTS)', gujaratiName: 'સાબરમતી પાવરહાઉસ', transitType: TransitType.amts),
    const StopModel(id: 'a_naroda', name: 'Naroda Terminus (AMTS)', gujaratiName: 'નરોડા ટર્મિનસ', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_vasna', name: 'Vasna Terminus (AMTS)', gujaratiName: 'વાસણા ટર્મિનસ', transitType: TransitType.amts),
    const StopModel(id: 'a_geeta_mandir', name: 'Geeta Mandir (AMTS)', gujaratiName: 'ગીતા મંદિર (એએમટીએસ)', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_maninagar', name: 'Maninagar Terminus (AMTS)', gujaratiName: 'મણિનગર ટર્મિનસ (એએમટીએસ)', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_sarangpur', name: 'Sarangpur (AMTS)', gujaratiName: 'સારંગપુર (એએમટીએસ)', transitType: TransitType.amts),
    const StopModel(id: 'a_sarkhej', name: 'Sarkhej Roza (AMTS)', gujaratiName: 'સરખેજ રોઝા', transitType: TransitType.amts),
    const StopModel(id: 'a_vastrapur_lake', name: 'Vastrapur Lake (AMTS)', gujaratiName: 'વસ્ત્રાપુર તળાવ', transitType: TransitType.amts),
    const StopModel(id: 'a_law_garden', name: 'Law Garden (AMTS)', gujaratiName: 'લો ગાર્ડન', transitType: TransitType.amts),
    const StopModel(id: 'a_cg_road', name: 'C.G. Road Panchvati (AMTS)', gujaratiName: 'સી.જી. રોડ પંચવટી', transitType: TransitType.amts),
    const StopModel(id: 'a_income_tax', name: 'Income Tax Ashram Road (AMTS)', gujaratiName: 'ઇન્કમ ટેક્સ આશ્રમ રોડ', transitType: TransitType.amts, isInterchange: true),
    const StopModel(id: 'a_delhi_darwaja', name: 'Delhi Darwaja (AMTS)', gujaratiName: 'દિલ્હી દરવાજા', transitType: TransitType.amts),
    const StopModel(id: 'a_shahpur', name: 'Shahpur Darwaja (AMTS)', gujaratiName: 'શાહપુર દરવાજા', transitType: TransitType.amts),
    const StopModel(id: 'a_kankaria', name: 'Kankaria Lake Zoo (AMTS)', gujaratiName: 'કાંકરિયા પ્રાણીસંગ્રહાલય', transitType: TransitType.amts),
    const StopModel(id: 'a_ctm', name: 'CTM Express Highway (AMTS)', gujaratiName: 'સીટીએમ એક્સપ્રેસ હાઈવે', transitType: TransitType.amts),
    const StopModel(id: 'a_odhav', name: 'Odhav Industrial Area (AMTS)', gujaratiName: 'ઓઢવ ઔદ્યોગિક વિસ્તાર', transitType: TransitType.amts),
    const StopModel(id: 'a_narol', name: 'Narol Cross Road (AMTS)', gujaratiName: 'નારોલ ક્રોસ રોડ', transitType: TransitType.amts),
    const StopModel(id: 'a_vatva', name: 'Vatva GIDC (AMTS)', gujaratiName: 'વાટવા જીઆઇડીસી', transitType: TransitType.amts),
    const StopModel(id: 'a_science_city', name: 'Science City Sola (AMTS)', gujaratiName: 'સાયન્સ સિટી સોલા', transitType: TransitType.amts),
    const StopModel(id: 'a_thaltej', name: 'Thaltej Cross Road (AMTS)', gujaratiName: 'થલતેજ ક્રોસ રોડ', transitType: TransitType.amts),
    const StopModel(id: 'a_gota', name: 'Gota Cross Road (AMTS)', gujaratiName: 'ગોટા ક્રોસ રોડ', transitType: TransitType.amts),
  ];

  // 4. EXPANDED TRANSIT ROUTES (METRO, BRTS, AMTS)
  static final List<RouteModel> initialRoutes = [
    // --- METRO LINES ---
    const RouteModel(
      id: 'metro_blue',
      routeNumber: 'Metro Blue',
      routeName: 'Thaltej Gam ⇄ Vastral Gam',
      transitType: TransitType.metro,
      origin: 'Thaltej Gam',
      destination: 'Vastral Gam',
      averageFrequencyMins: 10,
      operatingHours: '06:20 AM - 10:05 PM',
      stopIds: [
        'm_thaltej_gam', 'm_thaltej', 'm_doordarshan', 'm_gurukul',
        'm_gu_univ', 'm_commerce_six', 'm_stadium', 'm_old_high_court',
        'm_sabarmati_river', 'm_shahpur', 'm_gheekanta', 'm_kalupur',
        'm_kankaria_east', 'm_apparel_park', 'm_amraiwadi', 'm_rabari_colony',
        'm_vastral', 'm_nirant_cross', 'm_vastral_gam'
      ],
    ),
    const RouteModel(
      id: 'metro_red',
      routeNumber: 'Metro Red',
      routeName: 'APMC Vasna ⇄ Motera Stadium',
      transitType: TransitType.metro,
      origin: 'APMC Vasna',
      destination: 'Motera Stadium',
      averageFrequencyMins: 10,
      operatingHours: '06:20 AM - 10:09 PM',
      stopIds: [
        'm_apmc', 'm_jivraj_park', 'm_rajiv_nagar', 'm_shreyas',
        'm_paldi', 'm_gandhigram', 'm_old_high_court', 'm_usmanpura',
        'm_vijay_nagar', 'm_vadaj_metro', 'm_ranip_metro',
        'm_sabarmati_rly', 'm_aec', 'm_sabarmati', 'm_motera'
      ],
    ),
    const RouteModel(
      id: 'metro_phase2_main',
      routeNumber: 'Metro Yellow Line (Phase 2)',
      routeName: 'Motera Stadium ⇄ Mahatma Mandir (Gandhinagar)',
      transitType: TransitType.metro,
      origin: 'Motera Stadium',
      destination: 'Mahatma Mandir',
      averageFrequencyMins: 45,
      operatingHours: '07:26 AM - 07:22 PM',
      stopIds: [
        'm_motera', 'm_koteshwar', 'm_vishwakarma', 'm_tapovan',
        'm_narmada_canal', 'm_koba_circle', 'm_juna_koba', 'm_koba_gam',
        'm_gnlu', 'm_raysan', 'm_randesan', 'm_dholakuva', 'm_infocity',
        'm_sector_1', 'm_sector_10a', 'm_sachivalaya', 'm_akshardham',
        'm_juna_sachivalaya', 'm_sector_16', 'm_sector_24', 'm_mahatma_mandir'
      ],
    ),
    const RouteModel(
      id: 'metro_gift_branch',
      routeNumber: 'Metro GIFT City Branch Line',
      routeName: 'GNLU ⇄ GIFT City',
      transitType: TransitType.metro,
      origin: 'GNLU',
      destination: 'GIFT City',
      averageFrequencyMins: 45,
      operatingHours: '07:43 AM - 07:30 PM',
      stopIds: [
        'm_gnlu', 'm_pdpu', 'm_gift_city'
      ],
    ),

    // --- BRTS CORRIDORS ---
    // Circular Ring Road Routes (101 Clockwise & 201 Anti-Clockwise)
    const RouteModel(
      id: 'brts_101',
      routeNumber: 'BRTS 101',
      routeName: 'Circular Clockwise (RTO ➔ Shivranjani ➔ Anjali ➔ CTM ➔ Naroda ➔ RTO)',
      transitType: TransitType.brts,
      origin: 'RTO Circle',
      destination: 'RTO Circle (Via Ring Road)',
      averageFrequencyMins: 6,
      operatingHours: '06:00 AM - 11:00 PM',
      stopIds: [
        'b_rto', 'b_ranip', 'b_bhavsar', 'b_akhbarnagar', 'b_pragatinagar',
        'b_shastrinagar', 'b_jaymangal', 'b_sola_cross', 'b_valinath',
        'b_memnagar', 'b_univ_brts', 'b_panjrapole', 'b_nehrunagar',
        'b_shivranjani', 'b_manekbaug', 'b_dharnidhar', 'b_anjali',
        'b_chandranagar', 'b_danilimda', 'b_ctm', 'b_rabari_colony',
        'b_soni_chali', 'b_naroda_cross', 'b_rto'
      ],
    ),
    const RouteModel(
      id: 'brts_201',
      routeNumber: 'BRTS 201',
      routeName: 'Circular Anti-Clockwise (RTO ➔ Naroda ➔ Soni ni Chali ➔ CTM ➔ Anjali ➔ RTO)',
      transitType: TransitType.brts,
      origin: 'RTO Circle',
      destination: 'RTO Circle (Via Naroda & CTM)',
      averageFrequencyMins: 6,
      operatingHours: '06:00 AM - 11:00 PM',
      stopIds: [
        'b_rto', 'b_naroda_cross', 'b_soni_chali', 'b_rabari_colony',
        'b_ctm', 'b_danilimda', 'b_chandranagar', 'b_anjali',
        'b_dharnidhar', 'b_manekbaug', 'b_shivranjani', 'b_nehrunagar',
        'b_panjrapole', 'b_univ_brts', 'b_memnagar', 'b_valinath',
        'b_sola_cross', 'b_jaymangal', 'b_shastrinagar', 'b_pragatinagar',
        'b_akhbarnagar', 'b_bhavsar', 'b_ranip', 'b_rto'
      ],
    ),

    // BRTS 1D (RTO Circle to Maninagar)
    const RouteModel(
      id: 'brts_1d',
      routeNumber: 'BRTS 1D',
      routeName: 'RTO Circle ⇄ Maninagar Railway Station',
      transitType: TransitType.brts,
      origin: 'RTO Circle',
      destination: 'Maninagar',
      averageFrequencyMins: 5,
      operatingHours: '06:00 AM - 11:00 PM',
      stopIds: [
        'b_rto', 'b_ranip', 'b_bhavsar', 'b_akhbarnagar', 'b_pragatinagar',
        'b_shastrinagar', 'b_jaymangal', 'b_sola_cross', 'b_valinath',
        'b_memnagar', 'b_univ_brts', 'b_panjrapole', 'b_gulbai_tekra',
        'b_blind_people', 'b_vastrapur_xing', 'b_nehrunagar', 'b_shivranjani',
        'b_jhansi_ki_rani', 'b_manekbaug', 'b_dharnidhar', 'b_anjali',
        'b_chandranagar', 'b_danilimda', 'b_kankaria_telav', 'b_maninagar'
      ],
    ),

    // BRTS 2D (ISKCON to Naroda)
    const RouteModel(
      id: 'brts_2d',
      routeNumber: 'BRTS 2D',
      routeName: 'ISKCON ⇄ Naroda Cross Road (via Shivranjani, Kalupur)',
      transitType: TransitType.brts,
      origin: 'ISKCON',
      destination: 'Naroda Cross Road',
      averageFrequencyMins: 5,
      operatingHours: '06:00 AM - 11:00 PM',
      stopIds: [
        'b_iskcon', 'b_keshavnagar', 'b_himmatlal_park', 'b_shivranjani',
        'b_nehrunagar', 'b_anjali', 'b_danilimda', 'b_geeta_mandir',
        'b_sarangpur', 'b_kalupur', 'b_soni_chali', 'b_naroda_cross'
      ],
    ),

    // BRTS 3D (RTO Circle to Zundal Circle via Chandkheda)
    const RouteModel(
      id: 'brts_3d',
      routeNumber: 'BRTS 3D',
      routeName: 'RTO Circle ⇄ Zundal Circle (via Chandkheda)',
      transitType: TransitType.brts,
      origin: 'RTO Circle',
      destination: 'Zundal Circle',
      averageFrequencyMins: 7,
      operatingHours: '06:15 AM - 10:30 PM',
      stopIds: [
        'b_rto', 'b_sabarmati_power', 'b_visat_junction', 'b_chandkheda',
        'b_tapovan', 'b_zundal_circle'
      ],
    ),

    // BRTS 4D (Sarkhej Roza to Naroda)
    const RouteModel(
      id: 'brts_4d',
      routeNumber: 'BRTS 4D',
      routeName: 'Sarkhej Roza ⇄ Naroda Cross Road',
      transitType: TransitType.brts,
      origin: 'Sarkhej Roza',
      destination: 'Naroda Cross Road',
      averageFrequencyMins: 7,
      operatingHours: '06:00 AM - 10:30 PM',
      stopIds: [
        'b_sarkhej_roza', 'b_sarkhej_sanand', 'b_anjali', 'b_danilimda',
        'b_geeta_mandir', 'b_sarangpur', 'b_kalupur', 'b_soni_chali',
        'b_naroda_cross'
      ],
    ),

    // BRTS 5D (Vasna to Naroda)
    const RouteModel(
      id: 'brts_5d',
      routeNumber: 'BRTS 5D',
      routeName: 'Vasna (Anjali) ⇄ Naroda Cross Road',
      transitType: TransitType.brts,
      origin: 'Anjali Cinema',
      destination: 'Naroda Cross Road',
      averageFrequencyMins: 6,
      operatingHours: '06:00 AM - 11:00 PM',
      stopIds: [
        'b_anjali', 'b_chandranagar', 'b_danilimda', 'b_geeta_mandir',
        'b_astodia', 'b_sarangpur', 'b_kalupur', 'b_soni_chali',
        'b_naroda_cross'
      ],
    ),

    // BRTS 7D (Sarkhej Roza to Kalupur Station)
    const RouteModel(
      id: 'brts_7d',
      routeNumber: 'BRTS 7D',
      routeName: 'Sarkhej Roza ⇄ Kalupur Railway Station',
      transitType: TransitType.brts,
      origin: 'Sarkhej Roza',
      destination: 'Kalupur',
      averageFrequencyMins: 8,
      operatingHours: '06:00 AM - 10:30 PM',
      stopIds: [
        'b_sarkhej_roza', 'b_anjali', 'b_dharnidhar', 'b_manekbaug',
        'b_nehrunagar', 'b_old_high_court', 'b_geeta_mandir',
        'b_sarangpur', 'b_kalupur'
      ],
    ),

    // BRTS 8D (Maninagar to Ghuma Gam / Bopal)
    const RouteModel(
      id: 'brts_8d',
      routeNumber: 'BRTS 8D',
      routeName: 'Maninagar ⇄ Ghuma Gam (via Shivranjani, ISKCON, Bopal)',
      transitType: TransitType.brts,
      origin: 'Maninagar',
      destination: 'Ghuma Gam',
      averageFrequencyMins: 6,
      operatingHours: '06:00 AM - 10:45 PM',
      stopIds: [
        'b_maninagar', 'b_kankaria_telav', 'b_danilimda', 'b_chandranagar',
        'b_anjali', 'b_dharnidhar', 'b_manekbaug', 'b_jhansi_ki_rani',
        'b_shivranjani', 'b_himmatlal_park', 'b_keshavnagar', 'b_iskcon',
        'b_ambli_gam', 'b_bopal_approach', 'b_ghuma_gam'
      ],
    ),

    // BRTS 9D (RTO Circle to Geeta Mandir via Town Hall / Old High Court)
    const RouteModel(
      id: 'brts_9d',
      routeNumber: 'BRTS 9D',
      routeName: 'RTO Circle ⇄ Geeta Mandir (via Old High Court)',
      transitType: TransitType.brts,
      origin: 'RTO Circle',
      destination: 'Geeta Mandir',
      averageFrequencyMins: 6,
      operatingHours: '06:00 AM - 11:00 PM',
      stopIds: [
        'b_rto', 'b_ranip', 'b_old_high_court', 'b_geeta_mandir',
        'b_sarangpur', 'b_kalupur'
      ],
    ),

    // BRTS 12D (RTO Circle to Kalupur via Ranip & Old High Court)
    const RouteModel(
      id: 'brts_12d',
      routeNumber: 'BRTS 12D',
      routeName: 'RTO Circle ⇄ Kalupur Railway Station',
      transitType: TransitType.brts,
      origin: 'RTO Circle',
      destination: 'Kalupur',
      averageFrequencyMins: 7,
      operatingHours: '06:00 AM - 11:00 PM',
      stopIds: [
        'b_rto', 'b_ranip', 'b_bhavsar', 'b_old_high_court',
        'b_geeta_mandir', 'b_sarangpur', 'b_kalupur'
      ],
    ),

    // BRTS 14D (Ghuma / Bopal to Soni ni Chali / Odhav)
    const RouteModel(
      id: 'brts_14d',
      routeNumber: 'BRTS 14D',
      routeName: 'Ghuma Gam (Bopal) ⇄ Soni ni Chali / Odhav',
      transitType: TransitType.brts,
      origin: 'Ghuma Gam',
      destination: 'Soni ni Chali',
      averageFrequencyMins: 8,
      operatingHours: '06:15 AM - 10:15 PM',
      stopIds: [
        'b_ghuma_gam', 'b_bopal_approach', 'b_ambli_gam', 'b_iskcon',
        'b_shivranjani', 'b_anjali', 'b_danilimda', 'b_ctm',
        'b_rabari_colony', 'b_soni_chali', 'b_odhav_fire', 'b_odhav_ring'
      ],
    ),

    // --- AMTS CITY FEEDER BUSES ---
    // AMTS 40/1 (Lal Darwaja to Bopal Gam)
    const RouteModel(
      id: 'amts_40_1',
      routeNumber: 'AMTS 40/1',
      routeName: 'Lal Darwaja ⇄ Bopal Gam (via Paldi, Shivranjani, ISKCON)',
      transitType: TransitType.amts,
      origin: 'Lal Darwaja',
      destination: 'Bopal Gam',
      averageFrequencyMins: 12,
      operatingHours: '05:30 AM - 10:30 PM',
      stopIds: [
        'a_lal_darwaja', 'a_income_tax', 'a_paldi', 'a_nehrunagar',
        'a_shivranjani', 'a_iskcon', 'a_bopal', 'a_ghuma'
      ],
    ),

    // AMTS 58 (Lal Darwaja to Chandkheda)
    const RouteModel(
      id: 'amts_58',
      routeNumber: 'AMTS 58',
      routeName: 'Lal Darwaja ⇄ Chandkheda (via Wadaj, RTO, Sabarmati)',
      transitType: TransitType.amts,
      origin: 'Lal Darwaja',
      destination: 'Chandkheda',
      averageFrequencyMins: 10,
      operatingHours: '06:00 AM - 10:00 PM',
      stopIds: [
        'a_lal_darwaja', 'a_income_tax', 'a_wadaj', 'a_rto',
        'a_sabarmati', 'a_chandkheda'
      ],
    ),

    // AMTS 151 (Lal Darwaja to Naroda Terminus)
    const RouteModel(
      id: 'amts_151',
      routeNumber: 'AMTS 151',
      routeName: 'Lal Darwaja ⇄ Naroda Terminus (via Kalupur, Sarangpur)',
      transitType: TransitType.amts,
      origin: 'Lal Darwaja',
      destination: 'Naroda Terminus',
      averageFrequencyMins: 8,
      operatingHours: '05:30 AM - 11:00 PM',
      stopIds: [
        'a_lal_darwaja', 'a_delhi_darwaja', 'a_kalupur', 'a_sarangpur',
        'a_naroda'
      ],
    ),

    // AMTS 13/1 (Kalupur Station to Vasna)
    const RouteModel(
      id: 'amts_13_1',
      routeNumber: 'AMTS 13/1',
      routeName: 'Kalupur Station ⇄ Vasna (via Geeta Mandir, Paldi)',
      transitType: TransitType.amts,
      origin: 'Kalupur Station',
      destination: 'Vasna',
      averageFrequencyMins: 10,
      operatingHours: '06:00 AM - 10:00 PM',
      stopIds: [
        'a_kalupur', 'a_sarangpur', 'a_geeta_mandir', 'a_paldi',
        'a_vasna'
      ],
    ),

    // AMTS 152 (Kalupur to Sarkhej Roza)
    const RouteModel(
      id: 'amts_152',
      routeNumber: 'AMTS 152',
      routeName: 'Kalupur Station ⇄ Sarkhej Roza (via Paldi, Vasna)',
      transitType: TransitType.amts,
      origin: 'Kalupur Station',
      destination: 'Sarkhej Roza',
      averageFrequencyMins: 15,
      operatingHours: '06:00 AM - 09:30 PM',
      stopIds: [
        'a_kalupur', 'a_geeta_mandir', 'a_paldi', 'a_vasna',
        'a_sarkhej'
      ],
    ),

    // AMTS 34/4 (Lal Darwaja to Vastrapur Lake)
    const RouteModel(
      id: 'amts_34_4',
      routeNumber: 'AMTS 34/4',
      routeName: 'Lal Darwaja ⇄ Vastrapur Lake (via Law Garden, C.G. Road)',
      transitType: TransitType.amts,
      origin: 'Lal Darwaja',
      destination: 'Vastrapur Lake',
      averageFrequencyMins: 15,
      operatingHours: '06:30 AM - 10:00 PM',
      stopIds: [
        'a_lal_darwaja', 'a_income_tax', 'a_law_garden', 'a_cg_road',
        'a_nehrunagar', 'a_vastrapur_lake'
      ],
    ),

    // AMTS 66/3 (Lal Darwaja to Sola Science City)
    const RouteModel(
      id: 'amts_66_3',
      routeNumber: 'AMTS 66/3',
      routeName: 'Lal Darwaja ⇄ Science City Sola (via Wadaj, Sola)',
      transitType: TransitType.amts,
      origin: 'Lal Darwaja',
      destination: 'Science City Sola',
      averageFrequencyMins: 15,
      operatingHours: '06:00 AM - 09:30 PM',
      stopIds: [
        'a_lal_darwaja', 'a_income_tax', 'a_wadaj', 'a_rto',
        'a_thaltej', 'a_science_city'
      ],
    ),

    // AMTS 138 (Kalupur Station to SG Highway / ISKCON)
    const RouteModel(
      id: 'amts_138',
      routeNumber: 'AMTS 138',
      routeName: 'Kalupur Station ⇄ ISKCON Cross Road (via Paldi, Shivranjani)',
      transitType: TransitType.amts,
      origin: 'Kalupur Station',
      destination: 'ISKCON',
      averageFrequencyMins: 10,
      operatingHours: '06:00 AM - 10:30 PM',
      stopIds: [
        'a_kalupur', 'a_geeta_mandir', 'a_paldi', 'a_nehrunagar',
        'a_shivranjani', 'a_iskcon'
      ],
    ),

    // AMTS 46 (Wadaj to Maninagar via Kankaria Lake)
    const RouteModel(
      id: 'amts_46',
      routeNumber: 'AMTS 46',
      routeName: 'Wadaj Terminus ⇄ Maninagar Terminus (via Income Tax, Kankaria)',
      transitType: TransitType.amts,
      origin: 'Wadaj',
      destination: 'Maninagar',
      averageFrequencyMins: 12,
      operatingHours: '06:00 AM - 10:00 PM',
      stopIds: [
        'a_wadaj', 'a_income_tax', 'a_geeta_mandir', 'a_kankaria',
        'a_maninagar'
      ],
    ),

    // AMTS 49 (Wadaj to Sarkhej Roza via Paldi, Vasna)
    const RouteModel(
      id: 'amts_49',
      routeNumber: 'AMTS 49',
      routeName: 'Wadaj Terminus ⇄ Sarkhej Roza (via Paldi, Vasna)',
      transitType: TransitType.amts,
      origin: 'Wadaj',
      destination: 'Sarkhej Roza',
      averageFrequencyMins: 15,
      operatingHours: '06:30 AM - 09:30 PM',
      stopIds: [
        'a_wadaj', 'a_income_tax', 'a_paldi', 'a_vasna', 'a_sarkhej'
      ],
    ),

    // AMTS 160 (Lal Darwaja to Odhav Industrial Area)
    const RouteModel(
      id: 'amts_160',
      routeNumber: 'AMTS 160',
      routeName: 'Lal Darwaja ⇄ Odhav Industrial Area (via Sarangpur, CTM)',
      transitType: TransitType.amts,
      origin: 'Lal Darwaja',
      destination: 'Odhav',
      averageFrequencyMins: 12,
      operatingHours: '06:00 AM - 10:00 PM',
      stopIds: [
        'a_lal_darwaja', 'a_sarangpur', 'a_kankaria', 'a_ctm', 'a_odhav'
      ],
    ),

    // AMTS 144 (Lal Darwaja to Narol & Vatva)
    const RouteModel(
      id: 'amts_144',
      routeNumber: 'AMTS 144',
      routeName: 'Lal Darwaja ⇄ Vatva GIDC (via Geeta Mandir, Narol)',
      transitType: TransitType.amts,
      origin: 'Lal Darwaja',
      destination: 'Vatva GIDC',
      averageFrequencyMins: 15,
      operatingHours: '06:00 AM - 09:30 PM',
      stopIds: [
        'a_lal_darwaja', 'a_geeta_mandir', 'a_narol', 'a_vatva'
      ],
    ),
  ];
}
