// Takes a small order list through eight popular libraries and prints a
// report. The output is the same whichever registry the packages came from.
import axios from 'axios';
import chalk from 'chalk';
import { Command } from 'commander';
import dayjs from 'dayjs';
import express from 'express';
import _ from 'lodash';
import { v5 as uuidv5 } from 'uuid';
import { z } from 'zod';

const ORDERS = [
  { item: 'widget', qty: 3, placed: '2026-01-05' },
  { item: 'gadget', qty: 1, placed: '2026-02-14' },
  { item: 'widget', qty: 2, placed: '2026-03-01' },
  { item: 'gizmo', qty: 5, placed: '2026-03-20' },
];

// commander: command-line options
const options = new Command()
  .name('libraries-demo')
  .option('--no-color', 'plain output')
  .parse()
  .opts();
const paint = (style, text) => (options.color ? style(text) : text);

// zod: validate the input
const Order = z.object({ item: z.string(), qty: z.number().int().positive(), placed: z.string() });
const orders = z.array(Order).parse(ORDERS);

// express: serve the summary on a local port
const app = express();
app.get('/summary', (_req, res) => {
  // lodash: total units per item
  const units = _.mapValues(_.groupBy(orders, 'item'), (group) => _.sumBy(group, 'qty'));
  // dayjs: date arithmetic
  const first = dayjs(_.minBy(orders, 'placed').placed);
  const last = dayjs(_.maxBy(orders, 'placed').placed);
  res.json({ units, orders: orders.length, spanDays: last.diff(first, 'day') });
});
const server = app.listen(0, '127.0.0.1');
await new Promise((resolve) => server.once('listening', resolve));

// axios: fetch it back
const { data } = await axios.get(`http://127.0.0.1:${server.address().port}/summary`);
server.close();

// chalk: terminal colours
console.log(paint(chalk.bold, '========== Order report =========='));
for (const [item, qty] of Object.entries(data.units)) {
  console.log(`${_.capitalize(item).padEnd(12)}${paint(chalk.green, `${qty} units`.padStart(10))}`);
}
console.log(`${data.orders} orders over ${data.spanDays} days`);

// uuid: a stable identifier for this report
console.log(`Report id: ${uuidv5(JSON.stringify(data), uuidv5.URL)}`);
