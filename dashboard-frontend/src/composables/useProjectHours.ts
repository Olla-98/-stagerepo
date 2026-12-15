
import { computed, type Ref } from 'vue'
import type { ProjectHours } from '../types'

export function useProjectHours(project: Ref<ProjectHours>) {
  const remaining = computed(
    () => project.value.budget - project.value.recorded,
  )

  const progress = computed(() => {
    const { budget, recorded } = project.value

    if (
      !Number.isFinite(budget) ||
      !Number.isFinite(recorded) ||
      budget <= 0
    ) {
      return 0
    }

    const percentage = (recorded / budget) * 100

    return Math.min(Math.max(percentage, 0), 100)
  })

  return {
    remaining,
    progress,
  }
}
