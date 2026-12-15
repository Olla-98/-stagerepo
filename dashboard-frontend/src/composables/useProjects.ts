
import { computed, ref } from 'vue'
import { apiRequest } from '../services/api'
import i18n from '../i18n'
import type { Project } from '../types'
import {
  clearProjectState,
  projects,
  projectsError,
  projectsLoaded,
  projectsLoading,
} from './projectState'
import { useAuth } from './useAuth'

type ProjectsState = 'idle' | 'loading' | 'loaded' | 'error'

const projectList = ref<Project[]>([])
const state = ref<ProjectsState>('idle')
const error = ref<string | null>(null)

let requestVersion = 0
let authListenersRegistered = false

function clearProjects() {
  // Ongeldige lopende aanvragen mogen de cache niet opnieuw vullen.
  requestVersion += 1

  projectList.value = []
  error.value = null
  state.value = 'idle'
}

function registerAuthListeners() {
  if (authListenersRegistered || typeof window === 'undefined') {
    return
  }

  window.addEventListener('nerdboard:session-changed', clearProjects)
  window.addEventListener('nerdboard:unauthorized', clearProjects)

  authListenersRegistered = true
}

export function useProjects() {
  const { token } = useAuth()

  registerAuthListeners()

  const projects = computed(() => projectList.value)
  const loading = computed(() => state.value === 'loading')
  const loaded = computed(
    () => state.value === 'loaded' || state.value === 'error',
  )

  async function loadProjects(): Promise<void> {
    // Voorkom dubbele gelijktijdige aanvragen.
    if (state.value === 'loading') {
      return
    }

    const currentRequest = ++requestVersion

    state.value = 'loading'
    error.value = null

    try {
      const result = await apiRequest<Project[]>('/projects', {
        token: token.value,
      })

      // Een latere login/logout of nieuwe aanvraag maakt dit resultaat ongeldig.
      if (currentRequest !== requestVersion) {
        return
      }

      if (!Array.isArray(result)) {
        throw new Error('De server gaf een ongeldige projectlijst terug.')
      }

      projectList.value = result
      state.value = 'loaded'
    } catch (loadError) {
      if (currentRequest !== requestVersion) {
        return
      }

      error.value = loadError instanceof Error
        ? loadError.message
        : 'Projectgegevens konden niet worden opgehaald.'

      state.value = 'error'
    }
  }

  return {
    projects,
    loading: projectsLoading,
    loaded: projectsLoaded,
    error: projectsError,
    loadProjects,
    clearProjects: clearProjectState,
  }
}
