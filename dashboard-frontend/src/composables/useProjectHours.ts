import { computed, type Ref } from 'vue'
import type { ProjectHours } from '../types'

export function useProjectHours(project: Ref<ProjectHours>) {
const usagePercent = computed(() => {
  const { budget, recorded } = project.value
  return budget > 0 ? Math.round((recorded / budget) * 100) : 0
})

const progress = computed(() => Math.min(usagePercent.value, 100))

return { usagePercent, progress }
}
