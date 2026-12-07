// PixFlow Medical: the ready phrases and the preferred wording (AlfaTrade for General Supplies, 2026-12-01; laboratory
// and pathology groups added 2026-12-07).
// The phrases are starting points for a normal result; the doctor reviews and edits every one of them. "___" marks a
// value or a description to fill in. An exam without "group" belongs to the radiology group.
window.PixFlowMedical = {
	groups: [
		{ key: "radiology", name: "الأشعة" },
		{ key: "lab", name: "التحاليل (المعمل)" },
		{ key: "pathology", name: "الباثولوجي" }
	],
	exams: [
		{ key: "ct-brain", name: "CT Brain", phrases: [
			"No intracranial haemorrhage, mass effect or midline shift.",
			"The ventricles and sulci are normal in size and configuration for the patient's age.",
			"Grey-white matter differentiation is preserved.",
			"The visualised paranasal sinuses and mastoid air cells are clear.",
			"No acute intracranial abnormality."
		] },
		{ key: "ct-chest", name: "CT Chest", phrases: [
			"The lungs are clear, with no focal consolidation, nodule or mass.",
			"No pleural or pericardial effusion.",
			"No mediastinal, hilar or axillary lymphadenopathy.",
			"The heart size is normal. The thoracic aorta is normal in calibre.",
			"No acute cardiopulmonary abnormality."
		] },
		{ key: "ct-abdomen", name: "CT Abdomen and Pelvis", phrases: [
			"The liver is normal in size and attenuation, with no focal lesion.",
			"The gallbladder, pancreas, spleen and adrenal glands are unremarkable.",
			"Both kidneys enhance symmetrically, with no hydronephrosis or calculi.",
			"No free fluid, free air or lymphadenopathy.",
			"The bowel loops are normal in calibre."
		] },
		{ key: "us-abdomen", name: "Ultrasound Abdomen", phrases: [
			"The liver is normal in size with homogeneous echotexture and no focal lesion.",
			"The gallbladder is normally distended with no calculi or wall thickening. The CBD is not dilated.",
			"The pancreas and spleen are unremarkable.",
			"Both kidneys are normal in size and echogenicity, with preserved corticomedullary differentiation and no hydronephrosis.",
			"No free fluid."
		] },
		{ key: "mri-spine", name: "MRI Lumbar Spine", phrases: [
			"Normal lumbar lordosis and vertebral body alignment.",
			"The vertebral bodies are normal in height and marrow signal.",
			"The intervertebral discs are normal in height and hydration.",
			"No disc herniation, spinal canal stenosis or neural foraminal narrowing.",
			"The conus medullaris terminates at a normal level."
		] },
		{ key: "xr-chest", name: "Chest X-ray", phrases: [
			"The lungs are clear.",
			"No pleural effusion or pneumothorax.",
			"The cardiomediastinal silhouette is within normal limits.",
			"The visualised bones are intact."
		] },
		{ key: "ar-us-abdomen", name: "سونار البطن (عربي)", rtl: true, phrases: [
			"الكبد طبيعي الحجم ومتجانس الصدى، ولا توجد به بؤر.",
			"المرارة طبيعية دون حصوات أو زيادة في سمك الجدار، والقناة المرارية غير متسعة.",
			"البنكرياس والطحال طبيعيان.",
			"الكليتان طبيعيتا الحجم والصدى، دون حصوات أو استسقاء.",
			"لا يوجد سائل حر بالبطن."
		] },
		{ key: "lab-cbc", group: "lab", name: "CBC / blood film", phrases: [
			"Complete blood count within the reference ranges.",
			"Red cells are normocytic and normochromic.",
			"White cell count and differential are within normal limits.",
			"Platelets are adequate in number and morphology.",
			"No abnormal or immature cells seen in the peripheral blood film."
		] },
		{ key: "lab-chemistry", group: "lab", name: "Chemistry", phrases: [
			"Fasting blood glucose is within the normal range.",
			"Renal function tests (urea and creatinine) are within normal limits.",
			"Liver function tests (ALT, AST, ALP, bilirubin and albumin) are within normal limits.",
			"Serum electrolytes (sodium, potassium, calcium) are within normal limits.",
			"Lipid profile is within the desirable range."
		] },
		{ key: "lab-coag", group: "lab", name: "Coagulation", phrases: [
			"Prothrombin time, INR and APTT are within normal limits.",
			"Fibrinogen level is within the reference range.",
			"D-dimer is not raised."
		] },
		{ key: "lab-urine", group: "lab", name: "Urinalysis", phrases: [
			"Urine is clear and pale yellow; specific gravity within normal limits.",
			"No protein, glucose, ketones or blood detected.",
			"Microscopy: 0-2 pus cells/HPF and 0-1 red cells/HPF; no casts or crystals.",
			"No bacteria, yeast or parasites seen."
		] },
		{ key: "lab-micro", group: "lab", name: "Culture and sensitivity", phrases: [
			"No growth after 48 hours of incubation.",
			"Significant growth of ___ (more than 100,000 CFU/mL).",
			"Antibiotic sensitivity is shown in the attached table.",
			"Mixed growth of skin flora, suggestive of contamination; a repeat sample is advised."
		] },
		{ key: "ar-lab", group: "lab", name: "تحاليل (عربي)", rtl: true, phrases: [
			"صورة الدم الكاملة في الحدود الطبيعية.",
			"سكر الدم الصائم في المعدل الطبيعي.",
			"وظائف الكلى (اليوريا والكرياتينين) في الحدود الطبيعية.",
			"وظائف الكبد في الحدود الطبيعية.",
			"تحليل البول: لا يوجد زلال أو سكر، والخلايا الصديدية في الحدود الطبيعية.",
			"المزرعة: لا يوجد نمو بعد 48 ساعة."
		] },
		{ key: "path-histo", group: "pathology", name: "Histopathology", phrases: [
			"Gross description: received in formalin a ___ measuring ___ cm.",
			"Microscopic description: sections show ___.",
			"No evidence of dysplasia or malignancy.",
			"The surgical margins are free of tumour.",
			"Lymphovascular and perineural invasion are not identified.",
			"Diagnosis: ___."
		] },
		{ key: "path-cyto", group: "pathology", name: "Cytology / Pap smear", phrases: [
			"Specimen adequacy: satisfactory for evaluation; transformation zone component present.",
			"Negative for intraepithelial lesion or malignancy (NILM).",
			"Fine needle aspiration: adequate cellularity; ___.",
			"No malignant cells seen."
		] },
		{ key: "ar-path", group: "pathology", name: "باثولوجي (عربي)", rtl: true, phrases: [
			"الفحص النسيجي: لا يوجد دليل على خلل التنسج أو ورم خبيث.",
			"الحواف الجراحية خالية من الورم.",
			"لا يوجد غزو للأوعية الليمفاوية أو الأعصاب.",
			"التشخيص: ___."
		] }
	],
	// Preferred wording: [as often written, as it should read]. Applied to the whole document only when the doctor asks.
	wording: [
		["heterogenous", "heterogeneous"],
		["homogenous", "homogeneous"],
		["hypoechogenic", "hypoechoic"],
		["hyperechogenic", "hyperechoic"],
		["c/w", "consistent with"],
		["s/p", "status post"],
		["b/l", "bilateral"],
		["w/o", "without"],
		["المراره", "المرارة"],
		["الكليه", "الكلية"],
		["الغده", "الغدة"],
		["الدرقيه", "الدرقية"],
		["الرئه", "الرئة"],
		["طبيعيه", "طبيعية"]
	]
};
