import pageTitle from 'ember-page-title/helpers/page-title';
import { on } from '@ember/modifier';
import Build from '../components/desk/build.gjs';
import Header from '../components/desk/header.gjs';
import Overview from '../components/desk/overview.gjs';
import Search from '../components/desk/search.gjs';
import Tables from '../components/desk/tables.gjs';
import Tray from '../components/tray/shell.gjs';
<template>
  {{pageTitle "Home"}}

  <div class="ui desk" {{on "click" @controller.tray.startFresh capture=true}}>
    <Header />

    <main class="gutter desk-main">
      {{#if @controller.view.isOld}}
        <Tables />
      {{else}}
        <Search
          @query={{@controller.q}}
          @publicOnly={{@controller.publicOnly}}
          @onQuery={{@controller.setQuery}}
          @onTogglePublic={{@controller.togglePublicOnly}}
        ><Overview /></Search>
      {{/if}}
    </main>

    <Build />
  </div>

  <Tray>{{outlet}}</Tray>
</template>
