(() => {
  const implementedWorkflows = new Set(["arcgis", "r"]);

  function initializeSelector(selector) {
    const options = (selector.dataset.options || "")
      .split(";")
      .map((item) => item.trim())
      .filter(Boolean)
      .map((item) => {
        const [value, ...label] = item.split("=");
        return { value: value.trim(), label: label.join("=").trim() };
      });
    const defaultLeft = selector.dataset.defaultLeft || options[0]?.value;
    const defaultRight = selector.dataset.defaultRight || "none";
    const stages = Array.from(document.querySelectorAll(".paired-workflow"));
    if (!options.length || !stages.length) return;

    const makeSelect = (label, id, selectedValue, allowNone = false) => {
      const wrapper = document.createElement("div");
      wrapper.className = "col-md-6";
      const labelElement = document.createElement("label");
      labelElement.className = "form-label";
      labelElement.htmlFor = id;
      labelElement.textContent = label;
      const select = document.createElement("select");
      select.className = "form-select";
      select.id = id;

      const choices = allowNone
        ? [{ value: "none", label: "No second workflow" }, ...options]
        : options;
      choices.forEach((choice) => {
        const option = document.createElement("option");
        option.value = choice.value;
        option.textContent = choice.label;
        option.selected = choice.value === selectedValue;
        select.append(option);
      });
      wrapper.append(labelElement, select);
      return { wrapper, select };
    };

    const controls = document.createElement("div");
    controls.className = "workflow-selector row g-3 mb-4";
    const left = makeSelect("First workflow", "workflow-left", defaultLeft);
    const right = makeSelect(
      "Second workflow (optional)", "workflow-right", defaultRight, true
    );
    controls.append(left.wrapper, right.wrapper);
    selector.replaceChildren(controls);

    const panels = stages.map((stage) =>
      Array.from(stage.querySelectorAll(".column[data-workflow]"))
    );

    function updateColumns() {
      if (left.select.value === right.select.value) {
        right.select.value = "none";
      }
      const selected = [left.select.value, right.select.value].filter(
        (value) => value !== "none"
      );
      panels.forEach((stagePanels) => {
        const stage = stagePanels[0]?.closest(".paired-workflow");
        stage?.classList.toggle("single-column", selected.length === 1);
        stagePanels.forEach((panel) => {
          const workflow = panel.dataset.workflow;
          const position = selected.indexOf(workflow);
          panel.classList.toggle("is-visible", position !== -1);
          panel.classList.toggle(
            "workflow-placeholder",
            position !== -1 && !implementedWorkflows.has(workflow)
          );
          panel.style.gridColumn = position === -1 ? "" : String(position + 1);
        });
      });
    }

    left.select.addEventListener("change", updateColumns);
    right.select.addEventListener("change", updateColumns);
    document.documentElement.classList.add("workflow-selector-ready");
    updateColumns(null);
  }

  function initializeSelectors() {
    document.querySelectorAll(".workflow-selector[data-options]").forEach(initializeSelector);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", initializeSelectors, { once: true });
  } else {
    initializeSelectors();
  }
})();
