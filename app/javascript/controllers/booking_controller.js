import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["start", "end", "total"]
  static values = { rate: Number }

  connect() {
    this.endOptions = Array.from(this.endTarget.options, option => option.cloneNode(true))
    this.updateEndTimes()
  }

  updateEndTimes() {
    const start = Number(this.startTarget.value)
    const previousEnd = this.endTarget.value
    const freeHours = new Set(Array.from(this.startTarget.options, option => Number(option.value)))
    let lastEnd = start

    while (freeHours.has(lastEnd) && lastEnd > 0) lastEnd += 1

    this.endTarget.replaceChildren(...this.endOptions
      .filter(option => !option.value || (Number(option.value) > start && Number(option.value) <= lastEnd))
      .map(option => option.cloneNode(true)))
    this.endTarget.value = Array.from(this.endTarget.options).some(option => option.value === previousEnd) ? previousEnd : ""
    this.updateTotal()
  }

  updateTotal() {
    const hours = Number(this.endTarget.value) - Number(this.startTarget.value)
    if (!this.startTarget.value || !this.endTarget.value || hours <= 0) {
      this.totalTarget.textContent = "Выберите начало и окончание для расчёта стоимости."
      return
    }

    const price = new Intl.NumberFormat("ru-RU", { style: "currency", currency: "RUB" }).format(this.rateValue * hours)
    this.totalTarget.textContent = `Длительность: ${hours} ч. · Предварительная стоимость: ${price}`
  }
}
