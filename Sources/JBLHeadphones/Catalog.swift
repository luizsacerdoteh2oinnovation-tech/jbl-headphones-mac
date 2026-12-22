// Gerado por gen_catalog.py a partir de jbl-app/Catalog.cs. Não edite à mão.

/// proto: "jbl", "jblold", "jbl4" (Bluetooth LE); "airoha", "haylou", "samsung" (clássico). pids: códigos do Device ID.
/// modes: n ruído, a ambiente, t talk-through, p transparência, d automático, o desligado (vazio = sem modos de ruído).
struct PhoneModel: Identifiable {
    let brand, category, name, img: String
    let featured: Bool
    let proto, pids, modes, btName: String
    var id: String { brand + "/" + name }
    var fullName: String { brand.hasPrefix("JBL") ? "JBL " + name : brand == "Haylou" ? "Haylou " + name : name }
}

enum Catalog {
    static let all: [PhoneModel] = [
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Buds", img: "welcome_wave_buds", featured: false, proto: "jbl", pids: "2090", modes: "ato", btName: "JBL WAVE BUDS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Buds 2", img: "welcome_wave_buds_2", featured: false, proto: "jbl", pids: "2100", modes: "nato", btName: "JBL Wave Buds 2"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Buds 3", img: "welcome_wave_buds_3_black", featured: false, proto: "jbl4", pids: "21AB", modes: "nato", btName: "JBL Wave Buds 3"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Beam", img: "welcome_wave_beam", featured: false, proto: "jbl", pids: "2091", modes: "ato", btName: "JBL WAVE BEAM"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Beam 2", img: "welcome_wave_beam_2", featured: false, proto: "airoha", pids: "20FE", modes: "nato", btName: "JBL Wave Beam 2"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Beam 3", img: "welcome_wave_beam_3_black", featured: false, proto: "jbl4", pids: "21AC", modes: "nato", btName: "JBL Wave Beam 3"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Flex", img: "welcome_wave_flex", featured: false, proto: "jbl", pids: "2092", modes: "ato", btName: "JBL WAVE FLEX"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Flex 2", img: "welcome_wave_flex_2", featured: false, proto: "jbl", pids: "20FF", modes: "ato", btName: "JBL Wave Flex 2"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Flex 3", img: "welcome_wave_flex_3_black", featured: false, proto: "jbl4", pids: "21AD", modes: "nato", btName: "JBL Wave Flex 3"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Buds", img: "tune_buds_welcome", featured: false, proto: "jbl", pids: "20B9,20BA", modes: "nato", btName: "JBL TUNE BUDS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Buds 2", img: "tune_buds_2_welcome", featured: false, proto: "jbl", pids: "210C", modes: "nato", btName: "JBL Tune Buds 2"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Buds 3", img: "tune_buds_3_black_welcome", featured: false, proto: "jbl4", pids: "21B7", modes: "nato", btName: "JBL Tune Buds 3"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Beam", img: "tune_beam_welcome", featured: false, proto: "jbl", pids: "20BB,20BC", modes: "nato", btName: "JBL TUNE BEAM"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Beam 2", img: "tune_beam_2_welcome", featured: false, proto: "jbl", pids: "210D", modes: "nato", btName: "JBL Tune Beam 2"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Beam 3", img: "tune_beam_3_black_welcome", featured: false, proto: "jbl4", pids: "21B8,21B9", modes: "nato", btName: "JBL Tune Beam 3"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Flex 2", img: "tune_flex_2_welcome", featured: false, proto: "jbl", pids: "210E", modes: "nato", btName: "JBL Tune Flex 2"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Flex 3", img: "tune_flex_3_black_welcome", featured: false, proto: "jbl4", pids: "21B6", modes: "nato", btName: "JBL Tune Flex 3"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune 130", img: "welcome_tune_130", featured: false, proto: "jbl", pids: "2049,204A", modes: "nato", btName: "JBL TUNE130NC TWS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune 230", img: "tune_230_welcome", featured: false, proto: "jbl", pids: "204B,204C", modes: "nato", btName: "JBL TUNE230NC TWS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Flex", img: "welcome_tune_330", featured: false, proto: "jbl", pids: "207F,2080", modes: "nato", btName: "JBL TUNE FLEX"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Free", img: "welcome_live_free", featured: false, proto: "airoha", pids: "201F,2024", modes: "nato", btName: "JBL LIVE FREE NC+ TWS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Free 2", img: "welcome_live_free2", featured: false, proto: "airoha", pids: "2067,2068", modes: "nato", btName: "JBL LIVE FREE 2 TWS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Flex", img: "welcome_live_flex", featured: false, proto: "jbl", pids: "2099,209A", modes: "no", btName: "JBL LIVE FLEX"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Pro", img: "live_pro_welcome", featured: false, proto: "jblold", pids: "2043,203B,2060", modes: "nato", btName: "JBL LIVE PRO+ TWS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Pro 2", img: "live_pro2_welcome", featured: false, proto: "jbl", pids: "2058,2059", modes: "nato", btName: "JBL LIVE PRO 2 TWS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Buds 4", img: "live_buds4_black_welcome", featured: false, proto: "jbl4", pids: "217B", modes: "nato", btName: "JBL Live Buds 4"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Beam 4", img: "live_beam4_black_welcome", featured: false, proto: "jbl4", pids: "2179", modes: "nato", btName: "JBL Live Beam 4"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Flex 4", img: "live_flex4_black_welcome", featured: false, proto: "jbl4", pids: "217D", modes: "nato", btName: "JBL Live Flex 4"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tour Pro", img: "welcome_tour_pro", featured: false, proto: "jbl", pids: "2020,202C", modes: "nato", btName: "JBL TOUR PRO+ TWS"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tour Pro 2", img: "tour_pro_2_welcome", featured: false, proto: "jbl", pids: "2093,2094,20E8", modes: "nato", btName: "JBL TOUR PRO 2"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tour Pro 3", img: "jbl_tour_pro3_20f2_black_welcome", featured: false, proto: "airoha", pids: "20F2", modes: "nato", btName: "JBL Tour Pro 3"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Reflect Mini", img: "welcome_reflect_mini", featured: false, proto: "airoha", pids: "201C,2027", modes: "nato", btName: "JBL REFLECT MINI NC"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Reflect Aero", img: "reflect_aero_welcome", featured: false, proto: "airoha", pids: "207B", modes: "nato", btName: "JBL Reflect Aero"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Reflect Flow Pro", img: "welcome_rfl_flow_pro_tws", featured: false, proto: "jblold", pids: "202D,202E", modes: "nato", btName: "JBL RFL FLOW PRO"),
        PhoneModel(brand: "JBL", category: "Intra-auriculares sem fio", name: "Club Pro+", img: "welcome_club_pro_n", featured: false, proto: "airoha", pids: "1F65,202B", modes: "nato", btName: "JBL CLUB PRO+ TWS"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 520BT", img: "tune_520_bt_welcome", featured: false, proto: "jbl", pids: "20B3,20F7", modes: "", btName: "JBL Tune 520BT"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 670NC", img: "welcome_tune_670nc", featured: false, proto: "airoha", pids: "20B5,20B6", modes: "nato", btName: "JBL Tune 670NC"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 720BT", img: "tune_720_bt_welcome", featured: false, proto: "jbl", pids: "20B4", modes: "", btName: "JBL Tune 720BT"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 730BT", img: "jbl_tune_730bt_2163_welcome", featured: false, proto: "jbl4", pids: "2163", modes: "", btName: "JBL Tune 730BT"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 770NC", img: "welcome_tune_770nc", featured: false, proto: "airoha", pids: "20B7,20B8", modes: "nato", btName: "JBL Tune 770NC"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Live 460NC", img: "live_460_welcome", featured: false, proto: "jblold", pids: "2031,2032", modes: "nato", btName: "JBL LIVE460NC"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Live 660NC", img: "live_660_welcome", featured: false, proto: "jblold", pids: "2033,2034", modes: "nato", btName: "JBL LIVE660NC"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Live 770NC", img: "welcome_live_770nc", featured: false, proto: "jbl", pids: "20CE,20CF", modes: "nato", btName: "JBL Live 770NC"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Tour One", img: "welcome_tour_one", featured: false, proto: "jbl", pids: "2021,2028", modes: "nato", btName: "JBL TOUR ONE"),
        PhoneModel(brand: "JBL", category: "Over-ear e on-ear", name: "Tour One M2", img: "welcome_tour_one2", featured: false, proto: "jbl", pids: "2085,2086", modes: "nato", btName: "JBL TOUR ONE M2"),
        PhoneModel(brand: "JBL", category: "Esportivos", name: "Endurance Run 3", img: "jbl_endurance_run_3_wireless_214f_welcome", featured: false, proto: "jbl4", pids: "214F", modes: "", btName: "JBL Endurance Run 3 Wireless"),
        PhoneModel(brand: "JBL", category: "Esportivos", name: "Endurance Peak 3", img: "welcome_endurance_peak3", featured: false, proto: "jbl", pids: "2083,2084,212A,212B", modes: "ato", btName: "JBL Endurance Peak 3"),
        PhoneModel(brand: "JBL", category: "Esportivos", name: "Endurance Peak 4", img: "jbl_endurance_peak_4_2151_welcome", featured: false, proto: "jbl4", pids: "2151", modes: "nato", btName: "JBL Endurance Peak 4"),
        PhoneModel(brand: "JBL", category: "Esportivos", name: "Endurance Race 2", img: "endurance_race_2_welcome", featured: false, proto: "airoha", pids: "2110", modes: "nato", btName: "JBL Endurance Race 2"),
        PhoneModel(brand: "JBL", category: "Esportivos", name: "Endurance Pace", img: "jbl_endurance_pace_2150_welcome", featured: false, proto: "jbl4", pids: "2150", modes: "", btName: "JBL Endurance Pace"),
        PhoneModel(brand: "JBL", category: "Gamer", name: "Quantum 910", img: "welcome_910", featured: false, proto: "airoha", pids: "2089", modes: "nto", btName: "JBL Quantum910"),
        PhoneModel(brand: "JBL", category: "Gamer", name: "Quantum TWS", img: "welcome_quantum", featured: false, proto: "airoha", pids: "207D,207E", modes: "nato", btName: "JBL Quantum TWS"),
        PhoneModel(brand: "JBL", category: "Gamer", name: "Quantum TWS Air", img: "quantum_tws_air_welcome", featured: false, proto: "airoha", pids: "20BD", modes: "ato", btName: "JBL Quantum TWS Air"),
        PhoneModel(brand: "JBL × Under Armour", category: "Over-ear e on-ear", name: "Project Rock", img: "welcome_ua_project_rock", featured: false, proto: "jbl", pids: "1F60,2044", modes: "nato", btName: "UA PROJECT ROCK"),
        PhoneModel(brand: "Haylou", category: "Over-ear e on-ear", name: "S30", img: "haylou_s30", featured: true, proto: "haylou", pids: "0014", modes: "npo", btName: "Haylou S30"),
        PhoneModel(brand: "Haylou", category: "Over-ear e on-ear", name: "S40", img: "haylou_s40", featured: true, proto: "haylou", pids: "0022", modes: "npdo", btName: "Haylou S40"),
        PhoneModel(brand: "Haylou", category: "Over-ear e on-ear", name: "S35 ANC", img: "haylou_s35", featured: false, proto: "haylou", pids: "0010", modes: "npo", btName: "S35 ANC"),
        PhoneModel(brand: "Haylou", category: "Intra-auriculares sem fio", name: "W1 ANC", img: "haylou_w1", featured: false, proto: "haylou", pids: "0012", modes: "npdo", btName: "Haylou W1 ANC"),
        PhoneModel(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds4 Pro", img: "samsung_buds4_pro", featured: false, proto: "samsung", pids: "", modes: "nado", btName: "Galaxy Buds4 Pro"),
        PhoneModel(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds4", img: "samsung_buds4", featured: false, proto: "samsung", pids: "", modes: "nado", btName: "Galaxy Buds4"),
        PhoneModel(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds3 Pro", img: "samsung_buds3_pro", featured: false, proto: "samsung", pids: "", modes: "nao", btName: "Galaxy Buds3 Pro"),
        PhoneModel(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds3", img: "samsung_buds3", featured: false, proto: "samsung", pids: "", modes: "nao", btName: "Galaxy Buds3"),
        PhoneModel(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds3 FE", img: "samsung_buds3_fe", featured: false, proto: "samsung", pids: "", modes: "nao", btName: "Galaxy Buds3 FE")
    ]
}
