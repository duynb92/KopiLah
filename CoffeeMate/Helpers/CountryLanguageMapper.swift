//
//  CountryLanguageMapper.swift
//  CoffeeMate
//
import AVFoundation

enum CountryLanguageMapper {
    // ISO 3166-1 alpha-2 → BCP 47 language tag
    static let languageMap: [String: String] = [
        // Europe
        "AL": "sq-AL", "AM": "hy-AM", "AT": "de-AT", "AZ": "az-AZ",
        "BA": "bs-BA", "BE": "nl-BE", "BG": "bg-BG", "BY": "be-BY",
        "CH": "de-CH", "CY": "el-CY", "CZ": "cs-CZ",
        "DE": "de-DE", "DK": "da-DK", "EE": "et-EE", "ES": "es-ES",
        "FI": "fi-FI", "FR": "fr-FR", "GB": "en-GB", "GE": "ka-GE",
        "GR": "el-GR", "HR": "hr-HR", "HU": "hu-HU", "IE": "en-IE",
        "IT": "it-IT", "KZ": "kk-KZ", "LT": "lt-LT", "LU": "fr-LU",
        "LV": "lv-LV", "MD": "ro-MD", "ME": "sr-ME", "MK": "mk-MK",
        "MT": "mt-MT", "NL": "nl-NL", "NO": "nb-NO", "PL": "pl-PL",
        "PT": "pt-PT", "RO": "ro-RO", "RS": "sr-RS", "RU": "ru-RU",
        "SE": "sv-SE", "SI": "sl-SI", "SK": "sk-SK", "TR": "tr-TR",
        "UA": "uk-UA", "UZ": "uz-UZ",
        // Americas
        "AR": "es-AR", "BO": "es-BO", "BR": "pt-BR", "CA": "en-CA",
        "CL": "es-CL", "CO": "es-CO", "CR": "es-CR", "CU": "es-CU",
        "DO": "es-DO", "EC": "es-EC", "GT": "es-GT", "HN": "es-HN",
        "JM": "en-JM", "MX": "es-MX", "NI": "es-NI", "PA": "es-PA",
        "PE": "es-PE", "PR": "es-PR", "PY": "es-PY", "SV": "es-SV",
        "TT": "en-TT", "US": "en-US", "UY": "es-UY", "VE": "es-VE",
        // Middle East & North Africa
        "AE": "ar-AE", "BH": "ar-BH", "DZ": "ar-DZ", "EG": "ar-EG",
        "IL": "he-IL", "IQ": "ar-IQ", "IR": "fa-IR", "JO": "ar-JO",
        "KW": "ar-KW", "LB": "ar-LB", "LY": "ar-LY", "MA": "ar-MA",
        "OM": "ar-OM", "QA": "ar-QA", "SA": "ar-SA", "SD": "ar-SD",
        "SY": "ar-SY", "TN": "ar-TN", "YE": "ar-YE",
        // Sub-Saharan Africa
        "AO": "pt-AO", "CM": "fr-CM", "CI": "fr-CI", "ET": "am-ET",
        "GH": "en-GH", "KE": "sw-KE", "MZ": "pt-MZ", "NG": "en-NG",
        "SN": "fr-SN", "TZ": "sw-TZ", "UG": "en-UG", "ZA": "af-ZA",
        // Asia (East & Southeast)
        "CN": "zh-CN", "HK": "zh-HK", "ID": "id-ID", "JP": "ja-JP",
        "KH": "km-KH", "KP": "ko-KP", "KR": "ko-KR", "LA": "lo-LA",
        "MM": "my-MM", "MN": "mn-MN", "MO": "zh-MO", "MY": "ms-MY",
        "PH": "fil-PH", "SG": "en-SG", "TH": "th-TH", "TW": "zh-TW",
        "VN": "vi-VN",
        // Asia (South)
        "AF": "ps-AF", "BD": "bn-BD", "IN": "hi-IN", "LK": "si-LK",
        "NP": "ne-NP", "PK": "ur-PK",
        // Oceania
        "AU": "en-AU", "FJ": "en-FJ", "NZ": "en-NZ",
    ]

    static func languageCode(for countryCode: String) -> String {
        languageMap[countryCode.uppercased()] ?? "en-US"
    }

    static func hasVoice(for countryCode: String) -> Bool {
        let tag = languageCode(for: countryCode)
        if AVSpeechSynthesisVoice(language: tag) != nil { return true }
        let lang = String(tag.split(separator: "-").first ?? Substring(tag))
        return AVSpeechSynthesisVoice(language: lang) != nil
    }
}
