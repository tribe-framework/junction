import pageTitle from 'ember-page-title/helpers/page-title';
import { on } from '@ember/modifier';
import Build from '../components/desk/build.gjs';
import Header from '../components/desk/header.gjs';
import Overview from '../components/desk/overview.gjs';
import Search from '../components/desk/search.gjs';
import SearchToggle from '../components/desk/search-toggle.gjs';
import TaskBox from '../components/desk/task-box.gjs';
import UploadBox from '../components/desk/upload-box.gjs';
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
        ><Overview /></Search>
      {{else}}
        <div class="desk-ask">
          <div>
            <TaskBox />
            <SearchToggle
              @isOn={{false}}
              @onToggle={{@controller.toggleSearching}}
            />
          </div>
          <UploadBox />
        </div>
        <Overview />
      {{/if}}
    </main>

    <Build />
  </div>

  <Tray>{{outlet}}</Tray>
</template>
