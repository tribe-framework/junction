import pageTitle from 'ember-page-title/helpers/page-title';
import Header from '../components/header.gjs';
import Search from '../components/search/index.gjs';
import Footer from '../components/footer.gjs';
<template>
  {{pageTitle 'Search'}}

  <Header @webapp={{@model.modules.webapp}} />

  <div class='px-2'>

    <main class='flex-shrink-0' style='min-height:75vh'>

      <div class='container-xxl px-2 mx-auto'>
        <Search
          @query={{@controller.q}}
          @publicOnly={{@controller.publicOnly}}
          @onSearch={{@controller.remember}}
        />
      </div>

    </main>

  </div>

  <Footer @webapp={{@model.modules.webapp}} />
  {{outlet}}
</template>
