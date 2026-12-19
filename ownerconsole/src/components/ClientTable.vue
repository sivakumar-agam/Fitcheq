<script setup lang="ts">
import Icon from './Icon.vue'
import StatusBadge from './StatusBadge.vue'
import { can } from '../lib/api'
import { date } from '../lib/format'

defineProps<{ clients: any[]; showTrainer?: boolean }>()
const emit = defineEmits<{ remind: [client: any] }>()
const tone = (n: number) => (n < 40 ? 'bad' : n < 70 ? 'warn' : '')
</script>

<template>
  <div class="table-wrap">
    <table>
      <thead>
        <tr><th>Client</th><th>Status</th><th>Workouts</th><th>Meals</th><th>Last seen</th><th v-if="showTrainer">Trainer</th><th><span class="sr-only">Actions</span></th></tr>
      </thead>
      <tbody>
        <tr v-for="c in clients" :key="c.id" class="link" @click="$router.push(`/members/${c.id}`)">
          <td><b>{{ c.name }}</b><div class="muted small num">{{ c.phone }}</div></td>
          <td>
            <StatusBadge :status="c.status" />
            <div v-if="c.daysAway >= 3" class="muted small">{{ c.daysAway }} days away</div>
          </td>
          <td v-for="[key, what] in [['workoutPercent', 'Workouts done'], ['mealPercent', 'Meals had']]" :key="key" style="min-width: 120px">
            <template v-if="c[key] !== null">
              <div class="small num">{{ c[key] }}%</div>
              <div class="bar" :class="tone(c[key])" role="progressbar" :aria-label="what" :aria-valuenow="c[key]" aria-valuemin="0" aria-valuemax="100"><i :style="{ width: c[key] + '%' }"></i></div>
            </template>
            <span v-else class="muted small">Nothing planned</span>
          </td>
          <td class="muted nowrap">{{ c.lastSeen ? date(c.lastSeen) : 'Never' }}</td>
          <td v-if="showTrainer">{{ c.trainerName ?? 'Unassigned' }}</td>
          <td class="right">
            <button v-if="can.coach() && c.daysAway >= 3" class="btn sm" type="button" @click.stop="emit('remind', c)"><Icon name="send" :size="14" />Remind</button>
          </td>
        </tr>
      </tbody>
    </table>
  </div>
</template>
