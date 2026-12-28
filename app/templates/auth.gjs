import pageTitle from 'ember-page-title/helpers/page-title';
import { Input } from '@ember/component';
import { on } from '@ember/modifier';
import Full from '../components/logo/full.gjs';
<template>
  {{pageTitle "Log in"}}

  <main class="ui entry">
    <Full @color="var(--ink)" @width="240" />

    <form class="ask entry-form" {{on "submit" @controller.submit}}>
      <label class="visually-hidden" for="password">Password</label>
      <Input
        id="password"
        class="ask-input"
        placeholder="Password"
        autocomplete="current-password"
        autofocus
        @type="password"
        @value={{@controller.auth.inputPassword}}
      />
      <button
        type="submit"
        class="button"
        disabled={{@controller.auth.isWorking}}
      >Log in</button>
    </form>
  </main>

  {{outlet}}
</template>
