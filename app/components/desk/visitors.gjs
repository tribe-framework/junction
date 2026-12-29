import Component from '@glimmer/component';
import { action } from '@ember/object';
import { LinkTo } from '@ember/routing';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { htmlSafe } from '@ember/template';
import { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';
import eq from 'ember-truth-helpers/helpers/eq';
import ENV from 'junction/config/environment';
import labelsOf from '../../utils/visitor-labels.js';

const RANGES = ['Realtime', 'Hours', 'Days', 'Weeks', 'Months'];
const LABEL_EVERY = { Realtime: 10, Hours: 5, Days: 7, Weeks: 3, Months: 2 };
const REFRESH_MS = 30000;
const SOURCE_TIPS = {
  Direct:
    'Visits that arrive without a referrer. These can come from messaging apps such as WhatsApp and Telegram, email apps, typed addresses, bookmarks, QR codes, PDFs and other documents, and sites that hide the referrer.',
};

const format = (number) => number.toLocaleString('en-IN');

export default class VisitorsComponent extends Component {
  @service auth;

  @tracked range = 'Days';
  @tracked hovered = null;
  @tracked points = [];
  @tracked sources = [];
  @tracked online = null;
  @tracked isAvailable = Boolean(ENV.PLAUSIBLE_EMBED_URL);
  timer = null;

  constructor(owner, args) {
    super(owner, args);
    if (this.isAvailable) this.load();
  }

  willDestroy() {
    super.willDestroy(...arguments);
    clearTimeout(this.timer);
  }

  async load() {
    const { range } = this;
    let data = null;
    try {
      const response = await fetch(
        this.auth.tribeUrl(`/visitors.php?range=${range.toLowerCase()}`),
        { headers: { Accept: 'application/json' } },
      );
      data = await response.json();
    } catch {
      data = null;
    }
    if (this.isDestroying || range !== this.range) return;

    if (data?.status === 'success' && data.points.length > 1) {
      this.points = data.points.map(({ date, value }) => ({
        value,
        ...labelsOf(range, date),
      }));
      this.sources = (data.sources ?? []).map(({ name, value }) => ({
        name,
        visitors: format(value),
        tip: SOURCE_TIPS[name],
      }));
      this.online = data.current ?? null;
    } else if (!this.points.length) {
      this.isAvailable = false;
      return;
    }
    if (range === 'Realtime') {
      clearTimeout(this.timer);
      this.timer = setTimeout(() => this.load(), REFRESH_MS);
    }
  }

  get last() {
    return this.points.length - 1;
  }

  get peak() {
    return Math.max(...this.points.map(({ value }) => value));
  }

  get step() {
    const half = Math.max(this.peak, 2) / 2;
    const base = 10 ** Math.floor(Math.log10(half));
    return [1, 2, 5, 10]
      .map((factor) => factor * base)
      .find((step) => step >= half);
  }

  get current() {
    return this.points[this.hovered ?? this.last];
  }

  get isOnline() {
    return this.range === 'Realtime' && this.hovered === null;
  }

  get currentValue() {
    if (!this.points.length) return '\u00a0';
    return format(this.isOnline ? this.online : this.current.value);
  }

  get currentLabel() {
    if (!this.points.length) return 'Loading';
    if (this.isOnline) return 'online in the last 5 minutes';
    const isLast = (this.hovered ?? this.last) === this.last;
    const suffix =
      isLast && !['Realtime', 'Hours'].includes(this.range) ? ', so far' : '';
    return `${this.current.label}${suffix}`;
  }

  x = (index) => (index / this.last) * 100;

  y = (value) => 100 - (value / (this.step * 2)) * 100;

  get path() {
    return this.points
      .map(
        ({ value }, index) =>
          `${index ? 'L' : 'M'}${this.x(index).toFixed(2)} ${this.y(value).toFixed(2)}`,
      )
      .join('');
  }

  get gridLines() {
    return [0, this.step, this.step * 2].map((value) => ({
      label: format(value),
      style: htmlSafe(`top:${this.y(value)}%`),
    }));
  }

  get ticks() {
    const { last } = this;
    return this.points
      .map(({ tick }, index) => ({ tick, index }))
      .filter(({ index }) => (last - index) % LABEL_EVERY[this.range] === 0)
      .map(({ tick, index }) => ({
        tick,
        style: htmlSafe(
          `left:${this.x(index)}%;transform:translateX(${index === last ? '-100%' : index === 0 ? '0' : '-50%'})`,
        ),
      }));
  }

  get lineStyle() {
    return htmlSafe(`left:${this.x(this.hovered ?? this.last)}%`);
  }

  get dotStyle() {
    return htmlSafe(
      `left:${this.x(this.hovered ?? this.last)}%;top:${this.y(this.current.value)}%`,
    );
  }

  get summary() {
    return `Visitors, ${this.range.toLowerCase()}, highest ${format(this.peak)}`;
  }

  @action
  show(range) {
    if (range === this.range) return;
    clearTimeout(this.timer);
    this.range = range;
    this.hovered = null;
    this.points = [];
    this.sources = [];
    this.load();
  }

  @action
  hover(event) {
    if (!this.points.length) return;
    const box = event.currentTarget.getBoundingClientRect();
    const index = Math.round(
      ((event.clientX - box.left) / box.width) * this.last,
    );
    this.hovered = Math.max(0, Math.min(this.last, index));
  }

  @action
  unhover() {
    this.hovered = null;
  }

  <template>
    {{#if this.isAvailable}}
      <section aria-labelledby="visitors-title">
        <div class="section-head">
          <h2 id="visitors-title" class="section-title">Visitors</h2>
          <div class="choices" role="group" aria-label="Show visitors by">
            {{#each RANGES as |range|}}
              <button
                type="button"
                class="choice"
                aria-pressed="{{eq range this.range}}"
                {{on "click" (fn this.show range)}}
              >{{range}}</button>
            {{/each}}
          </div>
        </div>

        <div class="section-head">
          <div class="chart-now" aria-live="polite">
            <span class="chart-value">{{this.currentValue}}</span>
            <span class="muted">{{this.currentLabel}}</span>
          </div>
          <LinkTo @route="desk.analytics" class="text-button link">
            View complete analytics
          </LinkTo>
        </div>

        <div
          class="chart"
          {{on "pointermove" this.hover}}
          {{on "pointerleave" this.unhover}}
        >
          {{#if this.points.length}}
            {{#each this.gridLines as |line|}}
              <div
                class="chart-grid"
                aria-hidden="true"
                style={{line.style}}
              ><span class="muted">{{line.label}}</span></div>
            {{/each}}
            <svg
              class="chart-line"
              role="img"
              aria-label={{this.summary}}
              viewBox="0 0 100 100"
              preserveAspectRatio="none"
            ><path
                d={{this.path}}
                vector-effect="non-scaling-stroke"
              ></path></svg>
            {{#unless (eq this.hovered null)}}
              <div class="chart-cross" style={{this.lineStyle}}></div>
            {{/unless}}
            <div class="chart-dot" style={{this.dotStyle}}></div>
          {{/if}}
        </div>
        <div class="chart-ticks muted" aria-hidden="true">
          {{#if this.points.length}}
            {{#each this.ticks as |tick|}}
              <span style={{tick.style}}>{{tick.tick}}</span>
            {{/each}}
          {{/if}}
        </div>

        {{#if this.sources.length}}
          <div class="chart-sources">
            <h3 class="section-title">Top external sources</h3>
            {{#each this.sources key="name" as |source|}}
              <div class="row">
                <span
                  class="row-title"
                  title={{source.tip}}
                >{{source.name}}</span>
                <span class="muted">{{source.visitors}}</span>
              </div>
            {{/each}}
          </div>
        {{/if}}
      </section>
    {{/if}}
  </template>
}
