// PixFlow Medical: the ready phrases and the preferred wording (AlfaTrade for General Supplies, 2026-12-01).
// The phrases are starting points for a normal study; the doctor reviews and edits every one of them.
window.PixFlowMedical = {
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
