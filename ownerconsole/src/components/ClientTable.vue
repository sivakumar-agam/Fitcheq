<script setup lang="ts">
import StatusBadge from './StatusBadge.vue'
import { can } from '../lib/api'
import { date } from '../lib/format'

defineProps<{ clients: any[]; showTrainer?: boolean }>()
const emit = defineEmits<{ remind: [client: any] }>()
</script>

<template>
  <div class="table-wrap">
    <table>
      <thead>
        <tr><th>Client</th><th>Status</th><th>Workouts</th><th>Meals</th><th>Last seen</th><th v-if="showTrainer">Trainer</th><th></th></tr>
      </thead>
      <tbody>
        <tr v-for="c in clients" :key="c.id" class="link" @click="$router.push(`/members/${c.id}`)">
          <td><b>{{ c.name }}</b><div class="muted small num">{{ c.phone }}</div></td>
          <td>
            <StatusBadge :status="c.status" />
            <div v-if="c.daysAway >= 3" class="muted small">{{ c.daysAway }} days away</div>
          </td>
          <td style="min-width: 120px">
            <template v-if="c.workoutPercent !== null">
              <div class="small num">{{ c.workoutPercent }}%</div>
              <div class="bar" :class="c.workoutPercent < 40 ? 'bad' : c.workoutPercent < 70 ? 'warn' : ''"><i :style="{ width: c.workoutPercent + '%' }"></i></div>
            </template>
            <span v-else class="muted small">Nothing planned</span>
          </td>
          <td style="min-width: 120px">
            <template v-if="c.mealPercent !== null">
              <div class="small num">{{ c.mealPercent }}%</div>
              <div class="bar" :class="c.mealPercent < 40 ? 'bad' : c.mealPercent < 70 ? 'warn' : ''"><i :style="{ width: c.mealPercent + '%' }"></i></div>
            </template>
            <span v-else class="muted small">Nothing planned</span>
          </td>
          <td class="muted nowrap">{{ c.lastSeen ? date(c.lastSeen) : 'Never' }}</td>
          <td v-if="showTrainer">{{ c.trainerName ?? 'Unassigned' }}</td>
          <td class="right">
            <button v-if="can.coach() && c.daysAway >= 3" class="btn sm" @click.stop="emit('remind', c)">Remind</button>
          </td>
        </tr>
      </tbody>
    </table>
  </div>
</template>
