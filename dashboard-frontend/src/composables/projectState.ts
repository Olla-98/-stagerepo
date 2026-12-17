import { ref } from 'vue'
import type { Project } from '../types'

export const projects = ref<Project[]>([])
export const projectsLoading = ref(false)
export const projectsError = ref('')
export const projectsLoaded = ref(false)

export function clearProjectState() {
  projects.value = []
  projectsError.value = ''
  projectsLoading.value = false
  projectsLoaded.value = false
}
