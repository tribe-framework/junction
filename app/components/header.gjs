import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import didInsert from '../modifiers/did-insert.js';
import eq from 'ember-truth-helpers/helpers/eq';
import Wordmark from './logo/wordmark.gjs';
import { on } from '@ember/modifier';
import HeaderNavItem from './header-nav-item.gjs';
import { fn, get } from '@ember/helper';
import { LinkTo } from '@ember/routing';

export default class HeaderComponent extends Component {
  @service auth;
  @service colormodes;
  @service blueprints;
  @service types;
  @service router;
  @service type;
  @service loom;

  constructor(owner, args) {
    super(owner, args);
    this.loom.ensureLoaded();
  }

  @action
  blueprintsDropdown() {
    document.querySelector('#blueprints-dropdown-btn').click();
  }

  @action
  changeType(type) {
    this.type.clearSearchQuery();
    this.type.editorJSOnTypeChange();
    this.type.currentType = type;
    this.type.loadTypeObjects();
    this.router.transitionTo('type', type);
  }

  @action
  toggleBarsIcon() {
    let el = document.querySelector('#main-menu-toggler');
    if (el.attributes['aria-expanded'].value == 'true')
      el.innerHTML = '<i class="fa-solid fa-xmark fs-1"></i>';
    else el.innerHTML = '<i class="fa-solid fa-bars-staggered fs-1"></i>';
  }

  @action
  collapseMenu() {
    document
      .querySelector('#navbarSupportedContent')
      .classList.remove('navbar-expand');
    document.querySelector('#navbarSupportedContent').classList.remove('show');
    document
      .querySelector('#navbarSupportedContent')
      .classList.add('navbar-collapse');
    document.querySelector('#main-menu-toggler').attributes[
      'aria-expanded'
    ].value = 'false';
    //document.querySelector('.tooltip.show').classList.remove('show');
    this.toggleBarsIcon();
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }
  <template>
    <nav
      class="fs-4 fs-light border-bottom border-5 border-primary navbar navbar-expand bg-{{this.colormodes.mode}}
        py-0"
      {{didInsert this.colormodes.initMode}}
    >
      {{#if @public}}

        <div class="px-3 container-fluid">
          <button
            id="main-menu-toggler"
            class="shadow-none navbar-toggler p-0"
            type="button"
            data-bs-toggle="collapse"
            data-bs-target="#navbarSupportedContent"
            aria-controls="navbarSupportedContent"
            aria-expanded="false"
            aria-label="Toggle navigation"
          >
            <i class="bars-staggered fs-1"></i>
          </button>
          <div class="collapse navbar-collapse" id="navbarSupportedContent">
            <ul class="navbar-nav me-auto text-end d-flex align-items-stretch">
              {{#if (eq this.colormodes.mode "light")}}
                <div class="d-flex py-3"><Wordmark
                    @width="140"
                    @color="var(--bs-black)"
                  /></div>
              {{else}}
                <div class="d-flex py-3"><Wordmark
                    @width="140"
                    @color="var(--bs-white)"
                  /></div>
              {{/if}}
            </ul>
          </div>
          <div class="d-flex align-items-center justify-content-end">
            <div
              class="fs-4 px-2 px-md-3 cursor-pointer"
              {{on "click" this.colormodes.changeMode}}
            >
              {{#if (eq this.colormodes.mode "dark")}}
                <i class="fa-solid fa-sun"></i>
              {{else}}
                <i class="fa-solid fa-moon"></i>
              {{/if}}
            </div>
          </div>
        </div>

      {{else}}
        <div class="container-fluid px-0">
          <button
            id="main-menu-toggler"
            {{on "click" this.toggleBarsIcon}}
            class="shadow-none navbar-toggler p-0"
            type="button"
            data-bs-toggle="collapse"
            data-bs-target="#navbarSupportedContent"
            aria-controls="navbarSupportedContent"
            aria-expanded="false"
            aria-label="Toggle navigation"
          >
            <i class="bars-staggered fs-1"></i>
          </button>
          <div class="collapse navbar-collapse" id="navbarSupportedContent">
            <ul class="navbar-nav me-auto text-end d-flex align-items-stretch">
              <li class="nav-item d-flex align-items-stretch">
                <a
                  href="/"
                  class="nav-link pt-2 px-3 px-lg-4 d-flex align-items-center justify-content-start"
                >
                  {{#if (eq this.colormodes.mode "light")}}
                    <div class="d-flex py-2"><Wordmark
                        @width="140"
                        @color="var(--bs-black)"
                      /></div>
                  {{else}}
                    <div class="d-flex py-2"><Wordmark
                        @width="140"
                        @color="var(--bs-white)"
                      /></div>
                  {{/if}}
                </a>
              </li>
            </ul>
          </div>
          <div class="d-flex align-items-center justify-content-end px-md-2">

            <div
              class="fs-4 px-2 px-md-3 cursor-pointer"
              {{on "click" this.colormodes.changeMode}}
            >
              {{#if (eq this.colormodes.mode "dark")}}
                <i class="fa-solid fa-sun"></i>
              {{else}}
                <i class="fa-solid fa-moon"></i>
              {{/if}}
            </div>

            <HeaderNavItem>
              <div class="fs-4 px-2 px-md-3 cursor-pointer btn-group">
                <div
                  id="blueprints-dropdown-btn"
                  class="dropdown-toggle"
                  data-bs-toggle="dropdown"
                >
                  <i class="fa-solid fa-circle-nodes"></i>
                </div>
                <ul
                  class="dropdown-menu dropdown-menu-end overflow-x-scroll overflow-y-scroll"
                  style="max-height:400px"
                >
                  <li><h6
                      class="dropdown-header text-capitalize"
                    >Blueprint</h6></li>
                  <li><a
                      class="dropdown-item"
                      data-bs-toggle="modal"
                      data-bs-target="#pasteBlueprintModal"
                      href="#"
                    >Paste a blueprint</a></li>
                  <li><a
                      {{on "click" this.blueprints.downloadCurrentBlueprint}}
                      class="dropdown-item"
                      href="#"
                    >Download current blueprint</a></li>
                  <li><a
                      {{on
                        "click"
                        this.blueprints.downloadCurrentSimplifiedBlueprint
                      }}
                      class="dropdown-item"
                      href="#"
                    >Download current simplified blueprint</a></li>
                  <li><a
                      {{on "click" this.blueprints.clearBlueprint}}
                      class="dropdown-item"
                      href="#"
                    >Reset current blueprint</a></li>
                  <li><a
                      class="dropdown-item"
                      {{on
                        "click"
                        (fn
                          this.changeType
                          (get this.types.json.modules "blueprint_record")
                        )
                      }}
                    >View all blueprints</a></li>

                  {{#if this.blueprints.myBlueprints}}
                    <li><hr class="dropdown-divider" /></li>

                    <li><h6 class="dropdown-header text-capitalize">Recently
                        used</h6></li>
                    {{#each this.blueprints.myBlueprints as |blueprint|}}
                      <li><a
                          {{on
                            "click"
                            (fn this.blueprints.changeBlueprint blueprint)
                          }}
                          class="dropdown-item"
                          href="#"
                        >{{blueprint.modules.title}}</a></li>
                    {{/each}}
                  {{/if}}

                </ul>
              </div>
            </HeaderNavItem>

            <HeaderNavItem>
              <div class="fs-3 cursor-pointer btn-group">
                <div
                  class="dropdown-toggle px-2 px-md-3"
                  data-bs-toggle="dropdown"
                >
                  <i class="fa-solid fa-ellipsis-vertical"></i>
                </div>
                <ul class="dropdown-menu dropdown-menu-end">
                  <li><a
                      class="dropdown-item"
                      {{on
                        "click"
                        (fn
                          this.changeType
                          (get this.types.json.modules "file_record")
                        )
                      }}
                    ><i class="fa-solid fa-cloud"></i> File Uploads</a></li>
                  <li><LinkTo class="dropdown-item" @route="dist"><i
                        class="fa-solid fa-layer-group"
                      ></i>
                      Dist Uploads</LinkTo></li>
                  <li><LinkTo class="dropdown-item" @route="applications"><i
                        class="fa-solid fa-code"
                      ></i>
                      Applications</LinkTo></li>
                  <li><LinkTo class="dropdown-item" @route="git"><i
                        class="fa-solid fa-code-branch"
                      ></i>
                      Git</LinkTo></li>
                  <li><LinkTo class="dropdown-item" @route="search"><i
                        class="fa-solid fa-magnifying-glass"
                      ></i>
                      Search</LinkTo></li>
                  <li><LinkTo class="dropdown-item" @route="access"><i
                        class="fa-solid fa-globe"
                      ></i>
                      Access</LinkTo></li>
                  {{#if this.loom.isLoom}}
                    <li><LinkTo class="dropdown-item" @route="threads"><i
                          class="fa-solid fa-network-wired"
                        ></i>
                        Threads</LinkTo></li>
                  {{/if}}
                  <li><a
                      class="dropdown-item"
                      {{on
                        "click"
                        (fn
                          this.changeType
                          (get this.types.json.modules "deleted_record")
                        )
                      }}
                    ><i class="fa-solid fa-recycle"></i>
                      Deleted Records</a></li>
                  <li><a
                      class="dropdown-item"
                      {{on
                        "click"
                        (fn
                          this.changeType
                          (get this.types.json.modules "apikey_record")
                        )
                      }}
                    ><i class="fa-solid fa-plug"></i> Junction API</a></li>
                  <li><hr class="dropdown-divider" /></li>
                  <li><a
                      class="dropdown-item"
                      data-bs-toggle="modal"
                      data-bs-target="#typesWebapp"
                    ><i class="fa-solid fa-gear"></i> Settings</a></li>
                  <li><a
                      class="dropdown-item"
                      data-bs-toggle="modal"
                      data-bs-target="#docsModal"
                    ><i class="fa-solid fa-book"></i> Docs</a></li>
                  <li><a
                      class="dropdown-item"
                      data-bs-toggle="modal"
                      data-bs-target="#versionUpgradesModal"
                    ><i class="fa-solid fa-circle-up"></i>
                      Versions</a></li>
                  <li><a
                      {{on "click" this.auth.logout}}
                      class="dropdown-item"
                      href="#"
                    ><i class="fa-solid fa-arrow-right-from-bracket"></i>
                      Logout</a></li>
                </ul>
              </div>
            </HeaderNavItem>
          </div>
        </div>

      {{/if}}
    </nav>

    {{yield}}
  </template>
}
