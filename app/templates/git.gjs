import pageTitle from 'ember-page-title/helpers/page-title';
import Header from '../components/header.gjs';
import PageSummaryCard from '../components/page-summary-card.gjs';
import Manager from '../components/git/manager.gjs';
import Footer from '../components/footer.gjs';
<template>
  {{pageTitle "Git"}}

  <Header @webapp={{@model.modules.webapp}} />

  <div class="px-2">

    <main class="flex-shrink-0" style="min-height:75vh">

      <div class="container-xxl px-0 mx-auto">
        <PageSummaryCard />

        <div class="col-lg-10 mx-auto">
          <Manager />
        </div>
      </div>

    </main>

  </div>

  <Footer @webapp={{@model.modules.webapp}} />
  {{outlet}}
</template>
