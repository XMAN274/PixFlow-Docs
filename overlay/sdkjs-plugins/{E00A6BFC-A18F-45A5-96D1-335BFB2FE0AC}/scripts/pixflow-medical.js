// PixFlow Medical: a PixFlow Docs plugin (AlfaTrade for General Supplies, 2026-12-01).
// Ready phrases are pasted at the cursor; the preferred wording is replaced in the whole document only when asked.
(function (window) {
	"use strict";
	var data = window.PixFlowMedical || { exams: [], wording: [] };

	function $(id) { return document.getElementById(id); }

	function status(text) { $("status").textContent = text; }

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
			button.addEventListener("click", function () {
				window.Asc.plugin.executeMethod("PasteText", [text + " "]);
				status("كُتبت العبارة عند المؤشر.");
			});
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
		data.exams.forEach(function (exam) {
			var option = document.createElement("option");
			option.value = exam.key;
			option.textContent = exam.name;
			select.appendChild(option);
		});
		select.addEventListener("change", function () { showExam(select.value); });
		$("fixWording").addEventListener("click", fixWording);
		showExam(select.value);
	};

	window.Asc.plugin.button = function () {
		this.executeCommand("close", "");
	};
})(window);
