const COLORS = { '+': 'text-success', '-': 'text-danger', '@': 'text-info' };

const lines = (text) =>
  text.split('\n').map((line) => ({
    line,
    color: /^(\+\+\+|---) /.test(line) ? 'fw-bold' : COLORS[line[0]],
  }));

<template>
  <pre
    class="small bg-body-tertiary border p-2 mb-2"
    style="max-height:420px"
  >{{#each (lines @diff.diff) as |entry|}}<span
        class={{entry.color}}
      >{{entry.line}}
      </span>{{/each}}</pre>
  {{#if @diff.truncated}}
    <div class="small text-muted mb-2">The diff is longer than shown.</div>
  {{/if}}
</template>
