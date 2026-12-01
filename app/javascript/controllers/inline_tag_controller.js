import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "list", "hint"]

  async add() {
    const rawValue = this.inputTarget.value.trim()
    if (!rawValue) {
      this.setHint("タグ名を入力してください", true)
      return
    }

    const token = document.querySelector('meta[name="csrf-token"]')?.content

    try {
      const response = await fetch("/tags", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          ...(token ? { "X-CSRF-Token": token } : {})
        },
        body: JSON.stringify({ name: rawValue })
      })

      const data = await response.json()
      if (!response.ok) {
        this.setHint(data.error || "タグの追加に失敗しました", true)
        return
      }

      this.appendOrCheckTag(data.id, data.name)
      this.inputTarget.value = ""
      this.setHint(`「${data.name}」を追加して選択しました`, false)
    } catch (_error) {
      this.setHint("通信エラーが発生しました", true)
    }
  }

  appendOrCheckTag(id, name) {
    const existingInput = this.listTarget.querySelector(`input[type="checkbox"][value="${id}"]`)
    if (existingInput) {
      existingInput.checked = true
      return
    }

    const label = document.createElement("label")
    label.className = "inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full border border-gray-200 bg-white text-sm text-gray-700 hover:border-blue-300 transition duration-200 cursor-pointer"

    const checkbox = document.createElement("input")
    checkbox.type = "checkbox"
    checkbox.name = "album[tag_ids][]"
    checkbox.value = id
    checkbox.checked = true
    checkbox.className = "rounded border-gray-300 text-blue-500 focus:ring-2 focus:ring-blue-200"

    const span = document.createElement("span")
    span.textContent = name

    label.appendChild(checkbox)
    label.appendChild(span)
    this.listTarget.appendChild(label)
  }

  setHint(message, isError) {
    if (!this.hasHintTarget) return
    this.hintTarget.textContent = message
    this.hintTarget.className = isError
      ? "mt-1 text-[11px] text-red-500"
      : "mt-1 text-[11px] text-blue-500"
  }
}