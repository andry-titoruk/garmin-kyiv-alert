# How alert data updates

[Українська версія](data-updates.md)

The widget requests data from the server and passes the result to the watch face, so both show the same state. Every request from the watch goes through the phone.

![BPMN diagram of data updates](data-updates.en.png)

Source file: [data-updates.en.bpmn](data-updates.en.bpmn), BPMN 2.0. Open or edit it at [demo.bpmn.io](https://demo.bpmn.io) or in Camunda Modeler.

| Condition | When new data arrives | What the watch face shows |
|---|---|---|
| Widget closed, phone nearby | Every 5 min: :00, :05, :10… | The latest data, usually no more than 5 min old |
| Widget map open | At once, then every 30 s | The same data when you return |
| Widget glance | Once, when it appears | The same data |
| No phone nearby | It does not | Previous data, then a grey map with “?” once it is over 15 min old |
| Widget not sending data (failure) | The watch face's first own request after about 10 min, then every 5 min | Data from its own request |
| Screen at rest | On the same schedule | A black screen, even during an alert |

After installation, open the widget once to start its background updates. Opening the watch face does not send a request. Garmin does not allow background requests more often than every 5 minutes.

**This is not a warning system.** Rely on sirens and the official alert apps.
