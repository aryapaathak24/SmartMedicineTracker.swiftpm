import Foundation
import SwiftUI


struct DrugInteraction: Codable, Identifiable {
    let id: UUID
    let drugA: String
    let drugB: String
    let description: String
    let severity: InteractionSeverity
    let recommendation: String

    enum CodingKeys: String, CodingKey { case drugA, drugB, description, severity, recommendation }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = UUID()
        drugA          = try c.decode(String.self, forKey: .drugA)
        drugB          = try c.decode(String.self, forKey: .drugB)
        description    = try c.decode(String.self, forKey: .description)
        severity       = try c.decode(InteractionSeverity.self, forKey: .severity)
        recommendation = try c.decode(String.self, forKey: .recommendation)
    }

    init(drugA: String, drugB: String, description: String,
         severity: InteractionSeverity, recommendation: String) {
        id = UUID()
        self.drugA = drugA; self.drugB = drugB; self.description = description
        self.severity = severity; self.recommendation = recommendation
    }
}

enum InteractionSeverity: String, Codable, CaseIterable {
    case mild = "mild", moderate = "moderate", severe = "severe"

    var color: Color {
        switch self {
        case .mild:     return Color(hex: "FBBF24")
        case .moderate: return Color(hex: "F97316")
        case .severe:   return Color(hex: "EF4444")
        }
    }
    var icon: String {
        switch self {
        case .mild:     return "exclamationmark.circle"
        case .moderate: return "exclamationmark.triangle.fill"
        case .severe:   return "xmark.octagon.fill"
        }
    }
    var label: String { rawValue.capitalized }
}

final class InteractionCheckerService: @unchecked Sendable {
    static let shared = InteractionCheckerService()
    private var db: [DrugInteraction] = []
    private init() { load() }

    private func load() {
        if let url = Bundle.main.url(forResource: "interactions", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let list = try? JSONDecoder().decode([DrugInteraction].self, from: data) {
            db = list; return
        }
        db = EmbeddedInteractions.all
    }

    func check(newMedicine: String, against others: [Medicine]) -> [DrugInteraction] {
        let n = newMedicine.lowercased()
        var results: [DrugInteraction] = []
        for med in others {
            let e = med.name.lowercased()
            let hits = db.filter { i in
                let a = i.drugA.lowercased(), b = i.drugB.lowercased()
                return (matches(a, n) && matches(b, e)) || (matches(b, n) && matches(a, e))
            }
            results.append(contentsOf: hits)
        }
        return results
    }

    private func matches(_ pattern: String, _ name: String) -> Bool {
        pattern.contains(name) || name.contains(pattern)
    }
}

// MARK: - Embedded 100+ interactions

enum EmbeddedInteractions {
    static let all: [DrugInteraction] = [
        .init(drugA:"Warfarin",drugB:"Aspirin",description:"Increased risk of bleeding.",severity:.severe,recommendation:"Avoid unless directed by physician."),
        .init(drugA:"Warfarin",drugB:"Ibuprofen",description:"NSAIDs increase anticoagulant effect and GI bleeding risk.",severity:.severe,recommendation:"Use acetaminophen for pain relief."),
        .init(drugA:"Warfarin",drugB:"Naproxen",description:"Increased bleeding risk.",severity:.moderate,recommendation:"Monitor INR closely."),
        .init(drugA:"Warfarin",drugB:"Fluconazole",description:"Fluconazole significantly increases warfarin effect.",severity:.severe,recommendation:"Monitor INR; reduce warfarin dose if needed."),
        .init(drugA:"Warfarin",drugB:"Metronidazole",description:"Significantly potentiates anticoagulant effect.",severity:.severe,recommendation:"Reduce warfarin; monitor INR every 2–3 days."),
        .init(drugA:"Warfarin",drugB:"Rifampicin",description:"Rifampicin dramatically reduces warfarin efficacy.",severity:.severe,recommendation:"Increase warfarin dose; monitor INR daily."),
        .init(drugA:"Warfarin",drugB:"Phenytoin",description:"Complex bidirectional interaction; unpredictable INR.",severity:.severe,recommendation:"Monitor INR and phenytoin levels frequently."),
        .init(drugA:"Warfarin",drugB:"Ciprofloxacin",description:"Ciprofloxacin can enhance anticoagulant effect.",severity:.moderate,recommendation:"Monitor INR during and after course."),
        .init(drugA:"Warfarin",drugB:"Vitamin K",description:"Vitamin K directly antagonizes warfarin.",severity:.moderate,recommendation:"Maintain consistent dietary vitamin K."),
        .init(drugA:"Warfarin",drugB:"Celecoxib",description:"Increased bleeding risk.",severity:.moderate,recommendation:"Monitor INR frequently."),
        .init(drugA:"Warfarin",drugB:"Testosterone",description:"Androgens increase anticoagulant effect.",severity:.moderate,recommendation:"Monitor INR; adjust warfarin dose."),
        .init(drugA:"Warfarin",drugB:"Sulfamethoxazole",description:"Potentiates anticoagulant effect.",severity:.moderate,recommendation:"Monitor INR during antibiotic course."),
        .init(drugA:"MAO Inhibitor",drugB:"SSRI",description:"Risk of serotonin syndrome — potentially fatal.",severity:.severe,recommendation:"Do not combine. 14-day washout period required."),
        .init(drugA:"MAO Inhibitor",drugB:"Meperidine",description:"Risk of serotonin syndrome and hyperpyrexia.",severity:.severe,recommendation:"Contraindicated. Use alternative analgesics."),
        .init(drugA:"MAO Inhibitor",drugB:"Dextromethorphan",description:"Risk of serotonin syndrome.",severity:.severe,recommendation:"Contraindicated. Avoid all cough preparations."),
        .init(drugA:"MAO Inhibitor",drugB:"Buspirone",description:"Risk of hypertensive crisis.",severity:.severe,recommendation:"Contraindicated. Allow washout period."),
        .init(drugA:"Metformin",drugB:"Alcohol",description:"Increased risk of lactic acidosis.",severity:.moderate,recommendation:"Avoid excessive alcohol consumption."),
        .init(drugA:"Metformin",drugB:"Contrast Dye",description:"Risk of contrast-induced lactic acidosis.",severity:.severe,recommendation:"Stop metformin 48h before contrast procedure."),
        .init(drugA:"Metformin",drugB:"Trimethoprim",description:"Trimethoprim increases metformin exposure.",severity:.moderate,recommendation:"Monitor for lactic acidosis symptoms."),
        .init(drugA:"Simvastatin",drugB:"Amiodarone",description:"Increased risk of myopathy and rhabdomyolysis.",severity:.severe,recommendation:"Limit simvastatin to 20mg/day."),
        .init(drugA:"Simvastatin",drugB:"Amlodipine",description:"Amlodipine increases simvastatin exposure.",severity:.moderate,recommendation:"Limit simvastatin to 20mg daily."),
        .init(drugA:"Atorvastatin",drugB:"Clarithromycin",description:"Macrolides increase statin levels; myopathy risk.",severity:.moderate,recommendation:"Temporarily hold statin during clarithromycin."),
        .init(drugA:"Statins",drugB:"Erythromycin",description:"Increased statin levels, myopathy risk.",severity:.moderate,recommendation:"Temporarily hold statin during erythromycin."),
        .init(drugA:"Clopidogrel",drugB:"Omeprazole",description:"Omeprazole reduces antiplatelet effect.",severity:.moderate,recommendation:"Use pantoprazole instead."),
        .init(drugA:"Clopidogrel",drugB:"Aspirin",description:"Dual antiplatelet increases bleeding risk.",severity:.moderate,recommendation:"Use only when clinically indicated."),
        .init(drugA:"ACE Inhibitor",drugB:"Potassium",description:"Risk of hyperkalemia.",severity:.moderate,recommendation:"Monitor potassium levels regularly."),
        .init(drugA:"ACE Inhibitor",drugB:"ARB",description:"Dual blockade increases hypotension and renal failure risk.",severity:.severe,recommendation:"Avoid combination in most cases."),
        .init(drugA:"ACE Inhibitor",drugB:"NSAIDs",description:"NSAIDs reduce antihypertensive efficacy; impair renal function.",severity:.moderate,recommendation:"Monitor blood pressure and renal function."),
        .init(drugA:"Methotrexate",drugB:"Aspirin",description:"Aspirin reduces renal clearance of methotrexate.",severity:.severe,recommendation:"Avoid combination. Use alternative analgesics."),
        .init(drugA:"Methotrexate",drugB:"Probenecid",description:"Probenecid increases methotrexate toxicity.",severity:.severe,recommendation:"Avoid combination; monitor for toxicity."),
        .init(drugA:"Digoxin",drugB:"Amiodarone",description:"Amiodarone increases digoxin plasma levels.",severity:.severe,recommendation:"Reduce digoxin by 50%; monitor levels."),
        .init(drugA:"Digoxin",drugB:"Quinidine",description:"Quinidine significantly increases digoxin levels.",severity:.severe,recommendation:"Reduce digoxin by 50%; monitor levels."),
        .init(drugA:"Digoxin",drugB:"Clarithromycin",description:"Macrolides increase digoxin levels.",severity:.severe,recommendation:"Monitor digoxin levels closely."),
        .init(drugA:"Lithium",drugB:"Ibuprofen",description:"NSAIDs can increase lithium to toxic range.",severity:.severe,recommendation:"Use acetaminophen instead."),
        .init(drugA:"Lithium",drugB:"Thiazide",description:"Thiazides increase lithium reabsorption and toxicity.",severity:.severe,recommendation:"Monitor lithium levels; consider alternative diuretic."),
        .init(drugA:"Lithium",drugB:"Haloperidol",description:"Risk of neurotoxicity and extrapyramidal effects.",severity:.moderate,recommendation:"Monitor for neurological symptoms."),
        .init(drugA:"Lithium",drugB:"Carbamazepine",description:"Increased risk of neurotoxicity.",severity:.moderate,recommendation:"Monitor for neurotoxic symptoms."),
        .init(drugA:"Ciprofloxacin",drugB:"Antacid",description:"Antacids reduce absorption of ciprofloxacin.",severity:.moderate,recommendation:"Take ciprofloxacin 2h before or 6h after antacids."),
        .init(drugA:"Ciprofloxacin",drugB:"Theophylline",description:"Ciprofloxacin increases theophylline levels.",severity:.severe,recommendation:"Monitor theophylline; reduce dose by 50%."),
        .init(drugA:"Sildenafil",drugB:"Nitrate",description:"Severe hypotension risk.",severity:.severe,recommendation:"Contraindicated. Do not use together."),
        .init(drugA:"Sildenafil",drugB:"Ritonavir",description:"Ritonavir dramatically increases sildenafil exposure.",severity:.severe,recommendation:"Contraindicated or use lowest dose with extreme caution."),
        .init(drugA:"Metronidazole",drugB:"Alcohol",description:"Disulfiram-like reaction: flushing, vomiting, tachycardia.",severity:.severe,recommendation:"Avoid alcohol during and 48h after metronidazole."),
        .init(drugA:"Carbamazepine",drugB:"Contraceptive",description:"Reduces efficacy of oral contraceptives.",severity:.moderate,recommendation:"Use additional contraceptive methods."),
        .init(drugA:"Carbamazepine",drugB:"Erythromycin",description:"Macrolides increase carbamazepine toxicity.",severity:.severe,recommendation:"Avoid combination; use alternative antibiotic."),
        .init(drugA:"SSRI",drugB:"Tramadol",description:"Risk of serotonin syndrome and seizures.",severity:.moderate,recommendation:"Monitor for serotonin syndrome signs."),
        .init(drugA:"SSRI",drugB:"Triptan",description:"Risk of serotonin syndrome.",severity:.moderate,recommendation:"Monitor for serotonin syndrome signs."),
        .init(drugA:"Fluoxetine",drugB:"Tramadol",description:"Risk of serotonin syndrome and seizures.",severity:.severe,recommendation:"Avoid; use alternative pain management."),
        .init(drugA:"Fluoxetine",drugB:"Warfarin",description:"SSRIs can increase anticoagulant effect.",severity:.moderate,recommendation:"Monitor INR when starting/stopping SSRI."),
        .init(drugA:"Paroxetine",drugB:"Codeine",description:"Paroxetine inhibits CYP2D6, reducing codeine conversion.",severity:.moderate,recommendation:"Use alternative analgesic."),
        .init(drugA:"Tamoxifen",drugB:"Paroxetine",description:"Paroxetine reduces tamoxifen active metabolite levels.",severity:.severe,recommendation:"Use alternative antidepressant."),
        .init(drugA:"Allopurinol",drugB:"Azathioprine",description:"Life-threatening myelosuppression risk.",severity:.severe,recommendation:"Reduce azathioprine to 25% of normal dose."),
        .init(drugA:"Beta Blocker",drugB:"Verapamil",description:"Additive AV nodal blockade; bradycardia risk.",severity:.severe,recommendation:"Avoid combination."),
        .init(drugA:"Beta Blocker",drugB:"Albuterol",description:"Beta blockers reduce albuterol efficacy in asthma.",severity:.severe,recommendation:"Avoid non-selective beta blockers in asthma."),
        .init(drugA:"Antidiabetic",drugB:"Beta Blocker",description:"Beta blockers mask hypoglycemia symptoms.",severity:.moderate,recommendation:"Monitor glucose closely."),
        .init(drugA:"Codeine",drugB:"Benzodiazepine",description:"Respiratory depression risk.",severity:.severe,recommendation:"Use lowest effective doses; monitor breathing."),
        .init(drugA:"Opioid",drugB:"Benzodiazepine",description:"Profound CNS and respiratory depression.",severity:.severe,recommendation:"Avoid combination."),
        .init(drugA:"Alprazolam",drugB:"Alcohol",description:"Additive CNS depression; respiratory risk.",severity:.severe,recommendation:"Avoid alcohol completely."),
        .init(drugA:"Spironolactone",drugB:"ACE Inhibitor",description:"Hyperkalemia risk.",severity:.moderate,recommendation:"Monitor potassium and renal function."),
        .init(drugA:"Spironolactone",drugB:"Potassium Supplement",description:"Severe hyperkalemia risk.",severity:.severe,recommendation:"Avoid potassium supplements unless monitored."),
        .init(drugA:"Furosemide",drugB:"Aminoglycoside",description:"Increased ototoxicity and nephrotoxicity.",severity:.severe,recommendation:"Monitor renal function and hearing."),
        .init(drugA:"Quinolone",drugB:"Iron",description:"Iron reduces quinolone absorption significantly.",severity:.moderate,recommendation:"Take quinolone 2h before or 6h after iron."),
        .init(drugA:"Tetracycline",drugB:"Dairy",description:"Calcium in dairy reduces tetracycline absorption.",severity:.mild,recommendation:"Take tetracycline 1h before or 2h after dairy."),
        .init(drugA:"Levothyroxine",drugB:"Calcium",description:"Calcium impairs levothyroxine absorption.",severity:.moderate,recommendation:"Separate doses by at least 4 hours."),
        .init(drugA:"Levothyroxine",drugB:"Iron",description:"Iron significantly reduces levothyroxine absorption.",severity:.moderate,recommendation:"Separate by at least 4 hours."),
        .init(drugA:"Levothyroxine",drugB:"Antacid",description:"Antacids reduce levothyroxine absorption.",severity:.moderate,recommendation:"Separate by at least 4 hours."),
        .init(drugA:"Tacrolimus",drugB:"Fluconazole",description:"Dramatically increases tacrolimus levels.",severity:.severe,recommendation:"Monitor levels closely; reduce dose."),
        .init(drugA:"Cyclosporine",drugB:"Grapefruit",description:"Grapefruit increases cyclosporine blood levels.",severity:.moderate,recommendation:"Avoid grapefruit products."),
        .init(drugA:"Colchicine",drugB:"Clarithromycin",description:"Colchicine toxicity risk.",severity:.severe,recommendation:"Use alternative antibiotic if possible."),
        .init(drugA:"Colchicine",drugB:"Cyclosporine",description:"Increased colchicine toxicity.",severity:.severe,recommendation:"Use lowest effective colchicine dose."),
        .init(drugA:"Phenytoin",drugB:"Isoniazid",description:"Isoniazid increases phenytoin toxicity.",severity:.moderate,recommendation:"Monitor phenytoin levels; reduce dose."),
        .init(drugA:"Phenytoin",drugB:"Fluconazole",description:"Fluconazole increases phenytoin levels.",severity:.severe,recommendation:"Monitor phenytoin levels closely."),
        .init(drugA:"Phenytoin",drugB:"Chloramphenicol",description:"Chloramphenicol increases phenytoin levels.",severity:.severe,recommendation:"Monitor phenytoin levels; consider alternative antibiotic."),
        .init(drugA:"Phenobarbital",drugB:"Contraceptive",description:"Enzyme induction reduces contraceptive efficacy.",severity:.severe,recommendation:"Use additional contraceptive methods."),
        .init(drugA:"Valproate",drugB:"Carbamazepine",description:"Carbamazepine reduces valproate levels.",severity:.moderate,recommendation:"Monitor levels and adjust dose."),
        .init(drugA:"Rifampicin",drugB:"Contraceptive",description:"Rifampicin significantly reduces contraceptive efficacy.",severity:.severe,recommendation:"Use non-hormonal contraception."),
        .init(drugA:"St. John's Wort",drugB:"Contraceptive",description:"Reduces hormonal contraceptive efficacy.",severity:.moderate,recommendation:"Use additional contraception."),
        .init(drugA:"St. John's Wort",drugB:"SSRI",description:"Risk of serotonin syndrome.",severity:.moderate,recommendation:"Avoid concurrent use."),
        .init(drugA:"Bisphosphonate",drugB:"Antacid",description:"Antacids impair bisphosphonate absorption.",severity:.moderate,recommendation:"Take bisphosphonate 30–60 min before other medications."),
        .init(drugA:"Methadone",drugB:"Antifungal",description:"Azoles increase methadone levels.",severity:.severe,recommendation:"Monitor for QT prolongation."),
        .init(drugA:"Haloperidol",drugB:"Levodopa",description:"Mutual antagonism.",severity:.moderate,recommendation:"Avoid in Parkinson's disease."),
        .init(drugA:"Levodopa",drugB:"Antipsychotic",description:"Antipsychotics antagonize levodopa efficacy.",severity:.moderate,recommendation:"Avoid conventional antipsychotics in Parkinson's."),
        .init(drugA:"Apixaban",drugB:"Aspirin",description:"Increased bleeding risk.",severity:.moderate,recommendation:"Use only if benefit outweighs risk."),
        .init(drugA:"Rivaroxaban",drugB:"NSAIDs",description:"Increased major bleeding risk.",severity:.moderate,recommendation:"Avoid regular NSAID use; use acetaminophen."),
        .init(drugA:"Dabigatran",drugB:"Amiodarone",description:"Amiodarone increases dabigatran plasma levels.",severity:.moderate,recommendation:"Reduce dabigatran dose; monitor for bleeding."),
        .init(drugA:"Amiodarone",drugB:"Metoprolol",description:"Additive bradycardia and AV block.",severity:.moderate,recommendation:"Monitor heart rate and ECG."),
        .init(drugA:"Nifedipine",drugB:"Grapefruit",description:"Grapefruit increases nifedipine bioavailability.",severity:.moderate,recommendation:"Avoid grapefruit juice."),
        .init(drugA:"Ketoconazole",drugB:"Astemizole",description:"Risk of cardiac arrhythmia.",severity:.severe,recommendation:"Contraindicated."),
        .init(drugA:"Azithromycin",drugB:"Hydroxychloroquine",description:"Additive QT prolongation risk.",severity:.severe,recommendation:"Avoid combination; use alternative antibiotic."),
        .init(drugA:"Sucralfate",drugB:"Fluoroquinolone",description:"Sucralfate reduces fluoroquinolone absorption.",severity:.moderate,recommendation:"Administer fluoroquinolone 2h before sucralfate."),
        .init(drugA:"Isotretinoin",drugB:"Tetracycline",description:"Increased intracranial pressure risk.",severity:.severe,recommendation:"Contraindicated combination."),
        .init(drugA:"Theophylline",drugB:"Erythromycin",description:"Erythromycin increases theophylline levels.",severity:.moderate,recommendation:"Monitor levels; reduce theophylline dose."),
        .init(drugA:"NSAIDs",drugB:"Thiazide",description:"NSAIDs reduce diuretic and antihypertensive effect.",severity:.moderate,recommendation:"Avoid regular NSAID use with diuretics."),
        .init(drugA:"Aminoglycoside",drugB:"NSAIDs",description:"Increased nephrotoxicity risk.",severity:.severe,recommendation:"Monitor renal function closely."),
        .init(drugA:"Clarithromycin",drugB:"Pimozide",description:"Risk of QT prolongation and arrhythmia.",severity:.severe,recommendation:"Contraindicated."),
        .init(drugA:"Fentanyl",drugB:"CYP3A4 Inhibitor",description:"Increased fentanyl exposure and overdose risk.",severity:.severe,recommendation:"Reduce fentanyl dose; monitor respiratory function."),
        .init(drugA:"Doxycycline",drugB:"Iron",description:"Iron chelates doxycycline, reducing absorption.",severity:.moderate,recommendation:"Separate by at least 2 hours."),
        .init(drugA:"Hydroxychloroquine",drugB:"Antacid",description:"Antacids may reduce hydroxychloroquine absorption.",severity:.mild,recommendation:"Separate by 4 hours."),
        .init(drugA:"Antihistamine",drugB:"CNS Depressant",description:"Additive sedation effect.",severity:.mild,recommendation:"Avoid driving; use caution."),
        .init(drugA:"Proton Pump Inhibitor",drugB:"Clopidogrel",description:"Reduced antiplatelet effect.",severity:.moderate,recommendation:"Use pantoprazole instead."),
        .init(drugA:"Azithromycin",drugB:"Antacid",description:"Antacids reduce azithromycin absorption.",severity:.mild,recommendation:"Separate by at least 2 hours."),
    ]
}
