const hoursFormatter = new Intl.NumberFormat('nl-NL', {
  maximumFractionDigits: 2,
})

const percentageFormatter = new Intl.NumberFormat('nl-NL', {
  maximumFractionDigits: 1,
})

export function formatHours(value: number): string {
  return Number.isFinite(value) ? hoursFormatter.format(value) : '–'
}

export function formatPercentage(value: number): string {
  return Number.isFinite(value) ? percentageFormatter.format(value) : '0'
}
