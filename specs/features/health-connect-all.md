# Health Connect, select all

One switch per direction to turn every data type on or off at once.

- [x] HCA-1 Above the per-type list sits an "All data types" block with a Write switch and a Read switch (keys `hc-write-all`, `hc-read-all`).
- [x] HCA-2 Turning one on asks Health Connect once for every type in that direction together with what is already on, and switches all five types on. A refusal leaves everything as it was and shows the usual message.
- [x] HCA-3 Turning one off switches all five types off in that direction and asks for no permission.
- [x] HCA-4 An All switch is on only when every type is on in that direction; turning one type off turns the All switch off, and turning the last one on turns it on.
