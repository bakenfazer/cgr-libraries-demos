package com.example.demo;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.google.common.collect.ImmutableList;
import com.google.common.collect.Ordering;
import com.google.gson.Gson;
import java.io.StringReader;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.apache.commons.collections4.Bag;
import org.apache.commons.collections4.bag.TreeBag;
import org.apache.commons.io.FileUtils;
import org.apache.commons.io.IOUtils;
import org.apache.commons.lang3.StringUtils;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Takes a small order list through nine popular libraries and prints a
 * report. The output is the same whichever repository the jars came from.
 */
public final class App {
  private static final Logger LOG = LoggerFactory.getLogger(App.class);

  private static final String ORDERS = """
      [{"item":"widget","qty":3,"bytes":1536},
       {"item":"gadget","qty":1,"bytes":1048576},
       {"item":"widget","qty":2,"bytes":2048},
       {"item":"gizmo","qty":5,"bytes":734003200}]
      """;

  record Order(String item, int qty, long bytes) {}

  public static void main(String[] args) throws Exception {
    // slf4j-api + logback-classic
    LOG.info("Starting libraries demo");

    // commons-io: read the input; gson: parse it
    String json = IOUtils.toString(new StringReader(ORDERS));
    List<Order> orders = ImmutableList.copyOf(new Gson().fromJson(json, Order[].class));

    // commons-collections4: count units per item
    Bag<String> units = new TreeBag<>();
    orders.forEach(o -> units.add(o.item(), o.qty()));

    // guava: find the largest order
    Order largest = Ordering.<Order>from((a, b) -> Long.compare(a.bytes(), b.bytes())).max(orders);

    // commons-lang3: text formatting
    System.out.println(StringUtils.center(" Order report ", 40, '='));
    for (String item : units.uniqueSet()) {
      System.out.println(StringUtils.rightPad(StringUtils.capitalize(item), 12)
          + StringUtils.leftPad(units.getCount(item) + " units", 10));
    }
    System.out.println("Largest payload: " + largest.item() + ", "
        + FileUtils.byteCountToDisplaySize(largest.bytes()));

    // jackson-databind: write the summary back out as JSON
    Map<String, Object> summary = new LinkedHashMap<>();
    summary.put("orders", orders.size());
    summary.put("totalUnits", units.size());
    summary.put("largest", largest.item());
    ObjectMapper mapper = new ObjectMapper().enable(SerializationFeature.INDENT_OUTPUT);
    System.out.println(mapper.writeValueAsString(summary));

    // ojdbc11: report the JDBC driver that would store the orders
    java.sql.Driver driver = new oracle.jdbc.OracleDriver();
    System.out.println("JDBC driver: Oracle " + driver.getMajorVersion() + "." + driver.getMinorVersion());

    LOG.info("Done");
  }

  private App() {}
}
