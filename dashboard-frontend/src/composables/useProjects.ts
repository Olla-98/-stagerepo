
import { ApiError, apiRequest } from '../services/api'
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

let requestVersion = 0
let authListenersRegistered = false

function clearProjects() {
  // Ongeldige lopende aanvragen mogen de cache niet opnieuw vullen.
  requestVersion += 1
  clearProjectState()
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

  async function loadProjects(): Promise<void> {
    // Voorkom dubbele gelijktijdige aanvragen.
    if (projectsLoading.value) {
      return
    }

    const currentRequest = ++requestVersion

    projectsLoading.value = true
    projectsLoaded.value = false
    projectsError.value = ''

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

      projects.value = result
      projectsLoaded.value = true
    } catch (loadError) {
      if (currentRequest !== requestVersion) {
        return
      }

      if (loadError instanceof ApiError && loadError.errorCode) {
        const key = `errors.${loadError.errorCode}`
        projectsError.value = i18n.global.t(key) === key
          ? i18n.global.t('dashboard.loadError')
          : i18n.global.t(key)
      } else {
        projectsError.value = i18n.global.t('dashboard.loadError')
      }

      projectsLoaded.value = true
    } finally {
      if (currentRequest === requestVersion) {
        projectsLoading.value = false
      }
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
