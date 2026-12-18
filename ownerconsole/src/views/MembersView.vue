<script setup lang="ts">
import { reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AppDialog from '../components/AppDialog.vue'
import InviteLink from '../components/InviteLink.vue'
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
function closeAdd() {
  adding.value = false
  if (route.query.add) void router.replace({ query: {} })
}
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Members</h1>
      <p class="muted">Everyone who trains at your gym.</p>
    </div>
    <button v-if="can.manageMembers() && can.writable()" class="btn primary" @click="openAdd">Add member</button>
  </div>
  <div class="stack">
    <div class="row">
      <input v-model="q" class="input" style="max-width: 260px" type="search" placeholder="Search name or phone" aria-label="Search members" />
      <select v-if="can.viewFees()" v-model="fee" class="input" style="width: 160px" aria-label="Fee status">
        <option value="">Any fee status</option><option value="paid">Paid</option><option value="due_soon">Due soon</option><option value="overdue">Overdue</option>
      </select>
      <select v-if="can.seeAllTrainers() || can.manageMembers()" v-model="trainerId" class="input" style="width: 170px" aria-label="Trainer">
        <option value="">All trainers</option><option value="none">Unassigned</option>
        <option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option>
      </select>
      <select v-model="status" class="input" style="width: 130px" aria-label="Member status">
        <option value="active">Active</option><option value="frozen">Frozen</option><option value="archived">Archived</option>
      </select>
    </div>
    <p v-if="error" class="notice danger">{{ error }}</p>
    <div class="card flush">
      <p v-if="loading" class="empty">Loading…</p>
      <div v-else-if="data && !data.length" class="empty">
        <p>{{ q || fee || trainerId ? 'No members match these filters.' : 'No members yet.' }}</p>
        <button v-if="!q && !fee && !trainerId && can.manageMembers() && can.writable()" class="btn primary" style="margin-top: 12px" @click="openAdd">Add the first member</button>
      </div>
      <div v-else class="table-wrap">
        <table>
          <thead><tr><th>#</th><th>Member</th><th>Trainer</th><th v-if="can.viewFees()">Fees</th><th>Joined</th></tr></thead>
          <tbody>
            <tr v-for="m in data" :key="m.id" class="link" @click="$router.push(`/members/${m.id}`)">
              <td class="muted num">{{ m.memberNo }}</td>
              <td><b>{{ m.name }}</b><div class="muted small num">{{ m.phone }}</div></td>
              <td>{{ m.trainerName ?? 'Unassigned' }}</td>
              <td v-if="can.viewFees()"><StatusBadge :status="m.fee" /><div class="muted small">{{ m.paidUntil ? `Paid to ${date(m.paidUntil)}` : 'Never paid' }}</div></td>
              <td class="muted nowrap">{{ date(m.joinedOn) }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>

  <AppDialog v-if="adding" open :title="created ? `${created.member.name} added` : 'Add member'" :confirm-label="created ? undefined : 'Add member'" :busy="busy" :error="addError" @close="closeAdd" @confirm="add">
    <template v-if="created">
      <p class="notice success">Member number {{ created.member.memberNo }} created.</p>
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
      <label class="field"><span>Height (cm)</span><input v-model.number="form.heightCm" class="input" type="number" min="50" max="260" /></label>
      <label class="field"><span>Weight (kg)</span><input v-model.number="form.weightKg" class="input" type="number" min="20" max="400" step="0.1" /></label>
      <label class="field"><span>Diet</span><select v-model="form.dietType" class="input"><option value="veg">Vegetarian</option><option value="non_veg">Non-vegetarian</option></select></label>
      <label class="field"><span>Goal</span><input v-model="form.goal" class="input" maxlength="200" placeholder="Lose 8 kg, build strength…" /></label>
      <label class="field"><span>Trainer</span><select v-model="form.trainerId" class="input"><option value="">Assign later</option><option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option></select></label>
      <label v-if="can.viewFees()" class="field"><span>Fee plan</span><select v-model="form.feePlanId" class="input"><option value="">None yet</option><option v-for="p in feePlans" :key="p.id" :value="p.id">{{ p.name }} · {{ money(p.pricePaise) }}</option></select></label>
    </div>
  </AppDialog>
</template>
