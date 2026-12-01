import { computed, type Ref } from 'vue'
import type { ProjectHours } from '../types'

export function useProjectHours(project: Ref<ProjectHours>) {
  const remaining = computed(() => project.value.budget - project.value.recorded)
  const progress = computed(() => {
    const { budget, recorded } = project.value
    return budget > 0 ? Math.min((recorded / budget) * 100, 100) : 0
  })

  return { remaining, progress }
const usagePercent = computed(() => {
  const { budget, recorded } = project.value
  return budget > 0 ? Math.round((recorded / budget) * 100) : 0
})

const progress = computed(() => Math.min(usagePercent.value, 100))

return { usagePercent, progress }
}
