// PixFlow Medical: a PixFlow Docs plugin (AlfaTrade for General Supplies, 2026-12-01; groups and Arabic paragraph
// direction added 2026-12-07).
// Ready phrases are written at the cursor; the preferred wording is replaced in the whole document only when asked.
// Paragraph direction uses only the plugin API (ApiParagraph.SetReadingOrder through callCommand):
// - an Arabic phrase written into a paragraph that has no English letters makes that paragraph right-to-left;
// - "Arabic paragraph" makes the paragraph at the cursor right-to-left;
// - "All Arabic paragraphs" does it for every paragraph of the document that has Arabic and no English letters.
// Nothing else in the paragraph changes (text, formatting, alignment).
(function (window) {
	"use strict";
	var data = window.PixFlowMedical || { groups: [], exams: [], wording: [] };

	function $(id) { return document.getElementById(id); }

	function status(text) { $("status").textContent = text; }

	// Runs in the editor: makes paragraphs right-to-left. Asc.scope.pfWhich: "current" (the paragraph at the cursor,
	// whatever it holds), "current-arabic" (the paragraph at the cursor if it has Arabic and no English letters) or
	// "all-arabic" (every such paragraph). Returns how many paragraphs it set.
	function setRtlInEditor() {
		var doc = Api.GetDocument();
		var which = Asc.scope.pfWhich;
		var list = which === "all-arabic" ? doc.GetAllParagraphs() : [doc.GetCurrentParagraph()];
		var count = 0;
		for (var i = 0; i < list.length; i++) {
			var paragraph = list[i];
			if (!paragraph) { continue; }
			var text = paragraph.GetText() || "";
			var arabicOnly = /[؀-ۿݐ-ݿ]/.test(text) && !/[A-Za-z]/.test(text);
			if (which === "current" || arabicOnly) {
				paragraph.SetReadingOrder("rtl");
				count++;
			}
		}
		return count;
	}

	function setRtl(which, done) {
		window.Asc.scope.pfWhich = which;
		window.Asc.plugin.callCommand(setRtlInEditor, false, true, function (count) { done(Number(count) || 0); });
	}

	function insertPhrase(text, rtl) {
		window.Asc.plugin.executeMethod("PasteText", [text + " "], function () {
			if (!rtl) { status("كُتبت العبارة عند المؤشر."); return; }
			setRtl("current-arabic", function (count) {
				status(count ? "كُتبت العبارة، والفقرة الآن من اليمين لليسار."
					: "كُتبت العبارة. الفقرة فيها كلام إنجليزي فبقي اتجاهها كما هو.");
			});
		});
	}

	function arabicParagraph() {
		setRtl("current", function (count) {
			status(count ? "أصبحت الفقرة من اليمين لليسار." : "ضع المؤشر في فقرة أولاً.");
		});
	}

	function allArabicParagraphs() {
		setRtl("all-arabic", function (count) {
			status(count ? "أصبحت " + count + " فقرة عربية من اليمين لليسار." : "لا توجد فقرات عربية خالصة في المستند.");
		});
	}

	function showExam(key) {
		var exam = data.exams.filter(function (item) { return item.key === key; })[0] || data.exams[0];
		var box = $("phrases");
		box.innerHTML = "";
		if (!exam) { return; }
		exam.phrases.forEach(function (text) {
			var button = document.createElement("button");
			button.type = "button";
			button.className = "phrase";
			button.dir = exam.rtl ? "rtl" : "ltr";
			button.textContent = text;
			button.addEventListener("click", function () { insertPhrase(text, !!exam.rtl); });
			box.appendChild(button);
		});
	}

	function fixWording() {
		data.wording.forEach(function (pair) {
			window.Asc.plugin.executeMethod("SearchAndReplace", [{ searchString: pair[0], replaceString: pair[1], matchCase: false }]);
		});
		status("صُحّحت الصياغة في المستند كله (" + data.wording.length + " كلمة معروفة). راجع التقرير.");
	}

	window.Asc.plugin.init = function () {
		var select = $("exam");
		var groups = data.groups && data.groups.length ? data.groups : [{ key: "radiology", name: "" }];
		groups.forEach(function (group) {
			var exams = data.exams.filter(function (exam) { return (exam.group || "radiology") === group.key; });
			if (!exams.length) { return; }
			var parent = select;
			if (group.name) {
				parent = document.createElement("optgroup");
				parent.label = group.name;
				select.appendChild(parent);
			}
			exams.forEach(function (exam) {
				var option = document.createElement("option");
				option.value = exam.key;
				option.textContent = exam.name;
				parent.appendChild(option);
			});
		});
		select.addEventListener("change", function () { showExam(select.value); });
		$("fixWording").addEventListener("click", fixWording);
		$("arabicParagraph").addEventListener("click", arabicParagraph);
		$("allArabicParagraphs").addEventListener("click", allArabicParagraphs);
		showExam(select.value);
	};

	window.Asc.plugin.button = function () {
		this.executeCommand("close", "");
	};
})(window);
