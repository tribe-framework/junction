import pageTitle from 'ember-page-title/helpers/page-title';
import { on } from '@ember/modifier';
import Build from '../components/desk/build.gjs';
import Header from '../components/desk/header.gjs';
import Objects from '../components/desk/objects.gjs';
import Search from '../components/desk/search.gjs';
import SearchToggle from '../components/desk/search-toggle.gjs';
import Start from '../components/desk/start.gjs';
import TaskBox from '../components/desk/task-box.gjs';
import Visitors from '../components/desk/visitors.gjs';
import Tray from '../components/tray/shell.gjs';
<template>
  {{pageTitle "Home"}}

  <div
    class="ui desk {{if @controller.tray.isBuildOpen 'desk-building'}}"
    {{on "click" @controller.tray.startFresh capture=true}}
  >
    <Header />

    <main class="gutter desk-main">
      {{#if @controller.isSearching}}
        <Search
          @query={{@controller.q}}
          @publicOnly={{@controller.publicOnly}}
          @onQuery={{@controller.setQuery}}
          @onTogglePublic={{@controller.togglePublicOnly}}
          @onToggle={{@controller.toggleSearching}}
        />
      {{else}}
        <TaskBox />
        <SearchToggle
          @isOn={{false}}
          @onToggle={{@controller.toggleSearching}}
        />
        {{#unless @controller.tray.isBuildOpen}}
          <div class="desk-overview">
            <Visitors />
            {{#if @controller.types.hasTracks}}
              <Objects />
            {{else}}
              <Start />
            {{/if}}
          </div>
        {{/unless}}
      {{/if}}
    </main>

    <Build />
  </div>

  <Tray>{{outlet}}</Tray>
</template>
