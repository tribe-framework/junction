import pageTitle from 'ember-page-title/helpers/page-title';
import Header from '../components/header.gjs';
import PageSummaryCard from '../components/page-summary-card.gjs';
import Slots from '../components/applications/slots.gjs';
import Footer from '../components/footer.gjs';
<template>
  {{pageTitle "Applications"}}

  <Header @webapp={{@model.modules.webapp}} />

  <div class="px-2">

    <main class="flex-shrink-0" style="min-height:75vh">

      <div class="container-xxl px-0 mx-auto">
        <PageSummaryCard />

        <div class="col-lg-10 mx-auto">
          <Slots />
        </div>
      </div>

    </main>

  </div>

  <Footer @webapp={{@model.modules.webapp}} />
  {{outlet}}
</template>
