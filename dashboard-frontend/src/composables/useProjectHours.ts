
import { computed, type Ref } from 'vue'
import type { ProjectHours } from '../types'

export function useProjectHours(project: Ref<ProjectHours>) {
  const remaining = computed(
    () => project.value.budget - project.value.recorded,
  )

  const percentage = computed(() => {
    const { budget, recorded } = project.value

    if (
      !Number.isFinite(budget) ||
      !Number.isFinite(recorded) ||
      budget <= 0
    ) {
      return 0
    }

    return (recorded / budget) * 100
  })

  const progress = computed(() => Math.min(Math.max(percentage.value, 0), 100))

  return {
    remaining,
    percentage,
    progress,
  }
}
