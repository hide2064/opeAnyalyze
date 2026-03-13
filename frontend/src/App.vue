<template>
  <div class="app">
    <!-- ナビゲーションタブ -->
    <div class="nav-bar">
      <span class="nav-logo">opeAnyalyze</span>
      <el-tabs v-model="activeTab" class="nav-tabs">
        <el-tab-pane label="RF試験ダッシュボード" name="rf" />
        <el-tab-pane label="汎用分析"             name="general" />
      </el-tabs>
    </div>

    <!-- ビュー切り替え -->
    <div class="app-content">
      <RfDashboardView v-if="activeTab === 'rf'" />
      <el-container v-else style="height: 100%">
        <el-aside width="320px">
          <AppSidebar />
        </el-aside>
        <el-main style="padding: 0; overflow: hidden">
          <AnalysisView />
        </el-main>
      </el-container>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import AppSidebar      from '@/components/layout/AppSidebar.vue'
import AnalysisView    from '@/views/AnalysisView.vue'
import RfDashboardView from '@/views/RfDashboardView.vue'

const activeTab = ref('rf')
</script>

<style>
* { box-sizing: border-box; margin: 0; padding: 0; }
body { font-family: 'Helvetica Neue', Helvetica, Arial, sans-serif; background: #f0f2f5; }

.app {
  display: flex;
  flex-direction: column;
  height: 100vh;
  overflow: hidden;
}
.nav-bar {
  display: flex;
  align-items: center;
  background: #fff;
  border-bottom: 1px solid #e4e7ed;
  padding: 0 16px;
  height: 48px;
  flex-shrink: 0;
  gap: 16px;
}
.nav-logo {
  font-size: 16px;
  font-weight: 700;
  color: #409eff;
  white-space: nowrap;
}
.nav-tabs {
  flex: 1;
}
.nav-tabs :deep(.el-tabs__header) {
  margin: 0;
}
.nav-tabs :deep(.el-tabs__nav-wrap::after) {
  display: none;
}
.app-content {
  flex: 1;
  overflow: hidden;
}
</style>
