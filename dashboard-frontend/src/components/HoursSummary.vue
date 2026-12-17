<script setup lang="ts">
import { formatHours } from '../utils/numberFormat'

defineProps<{
  budget: number
  recorded: number
  remaining: number
  budgetLabel?: string
}>()
</script>

<template>
  <div class="hours-grid">
    <div class="hours-stat">
      <span class="hours-stat__label">{{ budgetLabel || $t('hours.budget') }}</span>
      <strong><span>{{ formatHours(budget) }}</span><small>{{ $t('hours.unit') }}</small></strong>
    </div>
    <div class="hours-stat">
      <span class="hours-stat__label">{{ $t('hours.recorded') }}</span>
      <strong><span>{{ formatHours(recorded) }}</span><small>{{ $t('hours.unit') }}</small></strong>
    </div>
    <div class="hours-stat hours-stat--remaining">
      <span class="hours-stat__label">{{ $t('hours.remaining') }}</span>
      <strong><span>{{ formatHours(remaining) }}</span><small>{{ $t('hours.unit') }}</small></strong>
    </div>
  </div>
</template>
