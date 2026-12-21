// Gerado por gen_catalog.py a partir de jbl-app/Catalog.cs. Não edite à mão.

struct Headphone: Identifiable {
    let brand: String
    let category: String
    let name: String
    let img: String
    let featured: Bool
    var id: String { brand + "/" + name }
}

enum Catalog {
    static let all: [Headphone] = [
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Buds", img: "welcome_wave_buds", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Buds 2", img: "welcome_wave_buds_2", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Buds 3", img: "welcome_wave_buds_3_black", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Beam", img: "welcome_wave_beam", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Beam 2", img: "welcome_wave_beam_2", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Beam 3", img: "welcome_wave_beam_3_black", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Flex", img: "welcome_wave_flex", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Flex 2", img: "welcome_wave_flex_2", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Wave Flex 3", img: "welcome_wave_flex_3_black", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Buds", img: "tune_buds_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Buds 2", img: "tune_buds_2_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Buds 3", img: "tune_buds_3_black_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Beam", img: "tune_beam_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Beam 2", img: "tune_beam_2_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Beam 3", img: "tune_beam_3_black_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Flex 2", img: "tune_flex_2_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune Flex 3", img: "tune_flex_3_black_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune 130", img: "welcome_tune_130", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune 230", img: "tune_230_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tune 330", img: "welcome_tune_330", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Free", img: "welcome_live_free", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Free 2", img: "welcome_live_free2", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Flex", img: "welcome_live_flex", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Pro", img: "live_pro_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Pro 2", img: "live_pro2_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Buds 4", img: "live_buds4_black_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Beam 4", img: "live_beam4_black_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Live Flex 4", img: "live_flex4_black_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tour Pro", img: "welcome_tour_pro", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tour Pro 2", img: "tour_pro_2_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Tour Pro 3", img: "jbl_tour_pro3_20f2_black_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Reflect Mini", img: "welcome_reflect_mini", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Reflect Aero", img: "reflect_aero_welcome", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Reflect Flow Pro", img: "welcome_rfl_flow_pro_tws", featured: false),
        Headphone(brand: "JBL", category: "Intra-auriculares sem fio", name: "Club Pro+", img: "welcome_club_pro_n", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 520BT", img: "tune_520_bt_welcome", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 670NC", img: "welcome_tune_670nc", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 720BT", img: "tune_720_bt_welcome", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 730BT", img: "jbl_tune_730bt_2163_welcome", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Tune 770NC", img: "welcome_tune_770nc", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Live 460NC", img: "live_460_welcome", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Live 660NC", img: "live_660_welcome", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Live 770NC", img: "welcome_live_770nc", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Tour One", img: "welcome_tour_one", featured: false),
        Headphone(brand: "JBL", category: "Over-ear e on-ear", name: "Tour One M2", img: "welcome_tour_one2", featured: false),
        Headphone(brand: "JBL", category: "Esportivos", name: "Endurance Run 3", img: "jbl_endurance_run_3_wireless_214f_welcome", featured: false),
        Headphone(brand: "JBL", category: "Esportivos", name: "Endurance Peak 3", img: "welcome_endurance_peak3", featured: false),
        Headphone(brand: "JBL", category: "Esportivos", name: "Endurance Peak 4", img: "jbl_endurance_peak_4_2151_welcome", featured: false),
        Headphone(brand: "JBL", category: "Esportivos", name: "Endurance Race 2", img: "endurance_race_2_welcome", featured: false),
        Headphone(brand: "JBL", category: "Esportivos", name: "Endurance Pace", img: "jbl_endurance_pace_2150_welcome", featured: false),
        Headphone(brand: "JBL", category: "Gamer", name: "Quantum 910", img: "welcome_910", featured: false),
        Headphone(brand: "JBL", category: "Gamer", name: "Quantum TWS", img: "welcome_quantum", featured: false),
        Headphone(brand: "JBL", category: "Gamer", name: "Quantum TWS Air", img: "quantum_tws_air_welcome", featured: false),
        Headphone(brand: "JBL × Under Armour", category: "Over-ear e on-ear", name: "Project Rock", img: "welcome_ua_project_rock", featured: false),
        Headphone(brand: "Haylou", category: "Over-ear e on-ear", name: "S30", img: "haylou_s30", featured: true),
        Headphone(brand: "Haylou", category: "Over-ear e on-ear", name: "S40", img: "haylou_s40", featured: true),
        Headphone(brand: "Haylou", category: "Over-ear e on-ear", name: "S35 ANC", img: "haylou_s35", featured: false),
        Headphone(brand: "Haylou", category: "Intra-auriculares sem fio", name: "W1 ANC", img: "haylou_w1", featured: false),
        Headphone(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds4 Pro", img: "samsung_buds4_pro", featured: false),
        Headphone(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds4", img: "samsung_buds4", featured: false),
        Headphone(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds3 Pro", img: "samsung_buds3_pro", featured: false),
        Headphone(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds3", img: "samsung_buds3", featured: false),
        Headphone(brand: "Samsung", category: "Intra-auriculares sem fio", name: "Galaxy Buds3 FE", img: "samsung_buds3_fe", featured: false)
    ]
}
