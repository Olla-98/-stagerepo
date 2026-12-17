<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useI18n } from 'vue-i18n'
import { useAuth } from '../composables/useAuth'
import { ApiError } from '../services/api'

const router = useRouter()
const route = useRoute()
const { t } = useI18n()
const { login, verifyLoginCode } = useAuth()
const email = ref('')
const code = ref('')
const codeSent = ref(false)
const message = ref('')
const submitting = ref(false)
const routeErrorMessage = computed(() => {
  if (route.query.error === 'connection') return t('login.connectionError')
  if (route.query.error === 'logout') return t('login.logoutError')
  if (route.query.error === 'session-expired') return t('login.sessionExpired')
  return ''
})

async function submitForm() {
  message.value = ''
  submitting.value = true
  try {
    if (codeSent.value) {
      await verifyLoginCode(email.value, code.value)
      await router.push({ name: 'dashboard' })
    } else {
      await login(email.value)
      codeSent.value = true
    }
  } catch (error) {
    if (error instanceof ApiError) {
      const key = error.errorCode ? `errors.${error.errorCode}` : null
      message.value = key && t(key) !== key ? t(key) : t('errors.request_failed')
    } else if (error instanceof TypeError) {
      message.value = t('login.connectionError')
    } else {
      message.value = t('login.requestFailed')
    }
  } finally {
    submitting.value = false
  }
}

function useDifferentEmail() {
  codeSent.value = false
  code.value = ''
  message.value = ''
}
</script>

<template>
  <div class="auth-page">
    <aside class="auth-intro">
      <div class="brand brand--large">
        <span class="brand-mark" aria-hidden="true">Logo</span>
        <span>{{ $t('brand.name') }}</span>
      </div>
      <div class="auth-intro__copy">
        <p class="eyebrow">{{ $t('login.introEyebrow') }}</p>
        <h1>{{ $t('login.introHeading') }}</h1>
        <p>{{ $t('login.introDescription') }}</p>
        <ul class="auth-benefits">
          <li>{{ $t('login.benefitProjects') }}</li>
          <li>{{ $t('login.benefitHours') }}</li>
        </ul>
      </div>
      <p class="auth-intro__foot">{{ $t('login.introFoot') }}</p>
    </aside>

    <main class="auth-main">
      <section class="auth-card" aria-labelledby="auth-heading">
        <p class="eyebrow">{{ $t('login.eyebrow') }}</p>
        <h2 id="auth-heading">{{ $t('login.welcome') }}</h2>
        <p class="auth-card__lead">{{ codeSent ? $t('login.codeLead') : $t('login.loginLead') }}</p>

        <form id="auth-form" class="auth-form" :aria-busy="submitting" @submit.prevent="submitForm">
          <label class="field">
            <span>{{ $t('login.email') }}</span>
            <input
              v-model="email"
              autocomplete="email"
              name="email"
              type="email"
              :placeholder="$t('login.emailPlaceholder')"
              required
              :readonly="codeSent"
            />
          </label>

          <label v-if="codeSent" class="field">
            <span>{{ $t('login.code') }}</span>
            <input
              v-model="code"
              autocomplete="one-time-code"
              name="code"
              type="text"
              inputmode="numeric"
              pattern="[0-9]{6}"
              maxlength="6"
              :placeholder="$t('login.codePlaceholder')"
              required
            />
          </label>

          <p v-if="message" class="form-message" role="alert">{{ message }}</p>
          <button class="button button--primary button--wide" type="submit" :disabled="submitting">
            {{ codeSent ? $t('login.verifyCode') : $t('login.sendCode') }}
          </button>
        </form>
        <button v-if="codeSent" class="auth-link" type="button" @click="useDifferentEmail">
          {{ $t('login.useDifferentEmail') }}
        </button>
        <p v-if="routeErrorMessage" class="form-message" role="alert">{{ routeErrorMessage }}</p>
        <p class="demo-explanation">{{ $t('login.secureConnection') }}</p>
      </section>
      <footer class="auth-contact">
        <span class="auth-contact__dot" aria-hidden="true"></span>
        {{ $t('login.contact') }}
      </footer>
    </main>
  </div>
</template>
