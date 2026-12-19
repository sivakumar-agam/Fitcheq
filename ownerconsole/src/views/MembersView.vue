<script setup lang="ts">
import { reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import InviteLink from '../components/InviteLink.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date, money } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'

const route = useRoute()
const router = useRouter()
const q = ref('')
const fee = ref(typeof route.query.fee === 'string' ? route.query.fee : '')
const trainerId = ref('')
const status = ref('active')
const { data, loading, error, reload } = useLoad(() =>
  api<any[]>('/members', { query: { q: q.value.trim(), fee: fee.value, trainerId: trainerId.value === 'none' ? undefined : trainerId.value, unassigned: trainerId.value === 'none' ? 'true' : undefined, status: status.value } }),
)
const { data: staff } = useLoad(async () => (can.viewStaff() ? (await api<any[]>('/staff')).filter((s) => s.role === 'trainer' && s.active) : []))
const { data: feePlans } = useLoad(async () => (can.viewFees() ? (await api<any[]>('/fee-plans')).filter((p) => p.active) : []))

let timer: ReturnType<typeof setTimeout>
watch(q, () => { clearTimeout(timer); timer = setTimeout(reload, 250) })
watch([fee, trainerId, status], reload)

/* Add member */
const adding = ref(route.query.add === '1' && can.manageMembers())
const form = reactive({ name: '', phone: '', email: '', gender: '', heightCm: '' as number | '', weightKg: '' as number | '', dietType: 'veg', goal: '', trainerId: '', feePlanId: '' })
const { busy, error: addError, run } = useAction()
const created = ref<{ member: any; inviteToken: string | null } | null>(null)
const blank = (v: string) => v.trim() || undefined

function openAdd() {
  Object.assign(form, { name: '', phone: '', email: '', gender: '', heightCm: '', weightKg: '', dietType: 'veg', goal: '', trainerId: '', feePlanId: '' })
  addError.value = ''
  created.value = null
  adding.value = true
}
async function add() {
  const ok = await run(async () => {
    created.value = await api('/members', {
      body: {
        name: form.name, phone: form.phone, email: blank(form.email), gender: form.gender || undefined,
        heightCm: form.heightCm || undefined, weightKg: form.weightKg || undefined, dietType: form.dietType,
        goal: blank(form.goal), trainerId: form.trainerId || undefined, feePlanId: form.feePlanId || undefined,
      },
    })
  })
  if (ok) await reload()
}
const initials = (name: string) => name.split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase()
const filtered = () => !!(q.value || fee.value || trainerId.value || status.value !== 'active')
function clearFilters() {
  q.value = ''
  fee.value = ''
  trainerId.value = ''
  status.value = 'active'
}
function closeAdd() {
  adding.value = false
  if (route.query.add) void router.replace({ query: {} })
}
</script>

<template>
  <PageHeader title="Members" eyebrow="Overview" icon="users" description="Everyone who trains at your gym.">
    <template v-if="data && !loading" #badges><span class="chip num">{{ data.length }}</span></template>
    <template v-if="can.manageMembers() && can.writable()" #actions><button class="btn primary" type="button" @click="openAdd"><Icon name="user-plus" :size="16" />Add member</button></template>
  </PageHeader>
  <div class="stack">
    <div class="toolbar">
      <div class="search"><Icon name="search" :size="16" /><input v-model="q" class="input" type="search" placeholder="Search name or phone" aria-label="Search members" /></div>
      <select v-if="can.viewFees()" v-model="fee" class="input" aria-label="Fee status">
        <option value="">Any fee status</option><option value="paid">Paid</option><option value="due_soon">Due soon</option><option value="overdue">Overdue</option>
      </select>
      <select v-if="can.seeAllTrainers() || can.manageMembers()" v-model="trainerId" class="input" aria-label="Trainer">
        <option value="">All trainers</option><option value="none">Unassigned</option>
        <option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option>
      </select>
      <select v-model="status" class="input" aria-label="Member status">
        <option value="active">Active</option><option value="frozen">Frozen</option><option value="archived">Archived</option>
      </select>
      <button v-if="filtered()" class="btn ghost sm" type="button" @click="clearFilters"><Icon name="x" :size="14" />Clear filters</button>
    </div>
    <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
    <Skeleton v-if="loading" kind="table" />
    <div v-else class="card flush">
      <EmptyState v-if="data && !data.length" :icon="filtered() ? 'search' : 'users'" :title="filtered() ? 'No members match these filters' : 'No members yet'" :text="filtered() ? 'Try a different search, or clear the filters.' : 'Add your first member. They get a link to set a password and see their plan in the member app.'">
        <button v-if="filtered()" class="btn" type="button" @click="clearFilters">Clear filters</button>
        <button v-else-if="can.manageMembers() && can.writable()" class="btn primary" type="button" @click="openAdd"><Icon name="user-plus" :size="16" />Add the first member</button>
      </EmptyState>
      <div v-else class="table-wrap">
        <table>
          <thead><tr><th>#</th><th>Member</th><th>Trainer</th><th v-if="can.viewFees()">Fees</th><th>Joined</th></tr></thead>
          <tbody>
            <tr v-for="m in data" :key="m.id" class="link" @click="$router.push(`/members/${m.id}`)">
              <td class="muted num">{{ m.memberNo }}</td>
              <td><div class="cell-main"><span class="ini">{{ initials(m.name) }}</span><div><b>{{ m.name }}</b><div class="muted small num">{{ m.phone }}</div></div></div></td>
              <td :class="{ muted: !m.trainerName }">{{ m.trainerName ?? 'Unassigned' }}</td>
              <td v-if="can.viewFees()"><StatusBadge :status="m.fee" /><div class="muted small">{{ m.paidUntil ? `Paid to ${date(m.paidUntil)}` : 'Never paid' }}</div></td>
              <td class="muted nowrap">{{ date(m.joinedOn) }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>

  <AppDialog v-if="adding" open wide :title="created ? `${created.member.name} added` : 'Add member'" :confirm-label="created ? undefined : 'Add member'" :busy="busy" :error="addError" @close="closeAdd" @confirm="add">
    <template v-if="created">
      <p class="notice success with-icon"><Icon name="check" :size="16" /><span>Member number {{ created.member.memberNo }} created.</span></p>
      <template v-if="created.inviteToken">
        <p>Send this link so they can set a password and sign in to the member app.</p>
        <InviteLink :token="created.inviteToken" />
      </template>
    </template>
    <div v-else class="form-grid">
      <label class="field"><span>Name</span><input v-model="form.name" class="input" required maxlength="120" /></label>
      <label class="field"><span>Mobile number</span><input v-model="form.phone" class="input" required inputmode="tel" placeholder="10-digit mobile" /><small>They sign in with this number.</small></label>
      <label class="field"><span>Email</span><input v-model="form.email" class="input" type="email" /></label>
      <label class="field"><span>Gender</span><select v-model="form.gender" class="input"><option value="">–</option><option value="male">Male</option><option value="female">Female</option><option value="other">Other</option></select></label>
      <div class="sub-title">Body and goal</div>
      <label class="field"><span>Height (cm)</span><input v-model.number="form.heightCm" class="input" type="number" min="50" max="260" /></label>
      <label class="field"><span>Weight (kg)</span><input v-model.number="form.weightKg" class="input" type="number" min="20" max="400" step="0.1" /></label>
      <label class="field"><span>Diet</span><select v-model="form.dietType" class="input"><option value="veg">Vegetarian</option><option value="non_veg">Non-vegetarian</option></select></label>
      <label class="field"><span>Goal</span><input v-model="form.goal" class="input" maxlength="200" placeholder="Lose 8 kg, build strength…" /></label>
      <div class="sub-title">Trainer and fees</div>
      <label class="field"><span>Trainer</span><select v-model="form.trainerId" class="input"><option value="">Assign later</option><option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option></select></label>
      <label v-if="can.viewFees()" class="field"><span>Fee plan</span><select v-model="form.feePlanId" class="input"><option value="">None yet</option><option v-for="p in feePlans" :key="p.id" :value="p.id">{{ p.name }} · {{ money(p.pricePaise) }}</option></select></label>
    </div>
    <template v-if="created && can.manageMembers() && can.writable()" #foot><button class="btn" type="button" @click="openAdd"><Icon name="user-plus" :size="16" />Add another</button></template>
  </AppDialog>
</template>
