// Individually reviewed SR28 preparations with none of the supported excluded
// ingredients. Use exact USDA IDs so updates never classify by name alone.
const plainFoodIds = <String>{
  '09001', // Acerola, (west indian cherry), raw
  '09021', // Apricots, raw
  '09042', // Blackberries, raw
  '09059', // Breadfruit, raw
  '09060', // Carambola, (starfruit), raw
  '09061', // Carissa, (natal-plum), raw
  '09062', // Cherimoya, raw
  '09063', // Cherries, sour, red, raw
  '09070', // Cherries, sweet, raw
  '09077', // Crabapples, raw
  '09078', // Cranberries, raw
  '09083', // Currants, european black, raw
  '09084', // Currants, red&white, raw
  '09086', // Custard-apple, (bullock's-heart), raw
  '09089', // Figs, raw
  '09107', // Gooseberries, raw
  '09129', // Grapes, muscadine, raw
  '09131', // Grapes, american type (slip skn), raw
  '09132', // Grapes, red or grn (euro type, such as thompson seedless), raw
  '09138', // Groundcherries, (cape-gooseberries or poha), raw
  '09139', // Guavas, common, raw
  '09140', // Guavas, strawberry, raw
  '09144', // Jackfruit, raw
  '09145', // Java-plum, (jambolan), raw
  '09146', // Jujube, raw
  '09148', // Kiwifruit, grn, raw
  '09149', // Kumquats, raw
  '09159', // Limes, raw
  '09164', // Litchis, raw
  '09172', // Longans, raw
  '09174', // Loquats, raw
  '09175', // Mammy-apple, (mamey), raw
  '09181', // Melons, cantaloupe, raw
  '09183', // Melons, casaba, raw
  '09184', // Melons, honeydew, raw
  '09190', // Mulberries, raw
  '09191', // Nectarines, raw
  '09192', // Oheloberries, raw
  '09218', // Tangerines, (mandarin oranges), raw
  '09226', // Papayas, raw
  '09231', // Passion-fruit, (granadilla), purple, raw
  '09236', // Peaches, yel, raw
  '09263', // Persimmons, japanese, raw
  '09265', // Persimmons, native, raw
  '09276', // Pitanga, (surinam-cherry), raw
  '09277', // Plantains, raw
  '09279', // Plums, raw
  '09286', // Pomegranates, raw
  '09287', // Prickly pears, raw
  '09295', // Pummelo, raw
  '09296', // Quinces, raw
  '09302', // Raspberries, raw
  '09307', // Rhubarb, raw
  '09311', // Roselle, raw
  '09312', // Rose-apples, raw
  '09313', // Sapodilla, raw
  '09314', // Sapote, mamey, raw
  '09315', // Soursop, raw
  '09321', // Sugar-apples, (sweetsop), raw
  '09322', // Tamarinds, raw
  '09326', // Watermelon, raw
  '09334', // Feijoa, raw
  '09340', // Pears, asian, raw
  '09427', // Abiyuch, raw
  '09428', // Rowal, raw
  '09433', // Clementines, raw
  '09520', // Kiwifruit, zespri sungold, raw
  '11007', // Artichokes, (globe or french), raw
  '11011', // Asparagus, raw
  '11080', // Beets, raw
  '11086', // Beet greens, raw
  '11096', // Broccoli raab, raw
  '11109', // Cabbage, raw
  '11112', // Cabbage, red, raw
  '11114', // Cabbage, savoy, raw
  '11116', // Cabbage, chinese (pak-choi), raw
  '11119', // Cabbage, chinese (pe-tsai), raw
  '11135', // Cauliflower, raw
  '11143', // Celery, raw
  '11147', // Chard, swiss, raw
  '11156', // Chives, raw
  '11161', // Collards, raw
  '11165', // Coriander (cilantro) leaves, raw
  '11167', // Corn, swt, yel, raw
  '11206', // Cucumber, peeled, raw
  '11209', // Eggplant, raw
  '11213', // Endive, raw
  '11215', // Garlic, raw
  '11216', // Ginger root, raw
  '11233', // Kale, raw
  '11241', // Kohlrabi, raw
  '11246', // Leeks, (bulb&lower leaf-portion), raw
  '11250', // Lettuce, butterhead (incl boston&bibb types), raw
  '11251', // Lettuce, cos or romaine, raw
  '11252', // Lettuce, iceberg (incl crisphead types), raw
  '11253', // Lettuce, grn leaf, raw
  '11257', // Lettuce, red leaf, raw
  '11278', // Okra, raw
  '11282', // Onions, raw
  '11291', // Onions, spring or scallions (incl tops&bulb), raw
  '11293', // Onions, welsh, raw
  '11294', // Onions, swt, raw
  '11298', // Parsnips, raw
  '11300', // Peas, edible-podded, raw
  '11304', // Peas, green, raw
  '11333', // Peppers, swt, grn, raw
  '11422', // Pumpkin, raw
  '11429', // Radishes, raw
  '11430', // Radishes, oriental, raw
  '11435', // Rutabagas, raw
  '11467', // Squash, smmr, crookneck&straightneck, raw
  '11475', // Squash, summer, scallop, raw
  '11477', // Squash, smmr, zucchini, incl skn, raw
  '11482', // Squash, winter, acorn, raw
  '11483', // Squash, wntr, acorn, ckd, bkd, wo/salt
  '11485', // Squash, wntr, butternut, raw
  '11486', // Squash, wntr, butternut, ckd, bkd, wo/salt
  '11488', // Squash, wntr, butternut, frz, ckd, bld, wo/salt
  '11489', // Squash, winter, hubbard, raw
  '11492', // Squash, wntr, spaghetti, raw
  '11527', // Tomatoes, green, raw
  '11564', // Turnips, raw
  '11591', // Watercress, raw
  '11622', // Kale, scotch, raw
  '11637', // Radishes, white icicle, raw
  '11641', // Squash, smmr, all var, raw
  '11643', // Squash, wntr, all var, raw
  '11644', // Squash, wntr, all var, ckd, bkd, wo/salt
  '11670', // Peppers, hot chili, grn, raw
  '11677', // Shallots, raw
  '11695', // Tomatoes, orange, raw
  '11696', // Tomatoes, yellow, raw
  '11739', // Broccoli, leaves, raw
  '11740', // Broccoli, flower clusters, raw
  '11741', // Broccoli, stalks, raw
  '11749', // Cabbage, common, freshly harvest, raw
  '11750', // Cabbage, common (danish, domestic, &pointed types), stored, raw
  '11819', // Peppers, hot chili, red, raw
  '11821', // Peppers, swt, red, raw
  '11863', // Squash, wntr, all var, ckd, bkd, w/salt
  '11864', // Squash, wntr, acorn, ckd, bkd, w/salt
  '11866', // Squash, wntr, butternut, ckd, bkd, w/salt
  '11867', // Squash, wntr, butternut, frz, ckd, bld, w/salt
  '11900', // Corn, sweet, white, raw
  '11951', // Peppers, sweet, yellow, raw
  '11952', // Radicchio, raw
  '11953', // Squash, zucchini, baby, raw
  '11954', // Tomatillos, raw
  '11957', // Fennel, bulb, raw
  '11959', // Arugula, raw
  '11960', // Carrots, baby, raw
  '11965', // Cauliflower, green, raw
  '11976', // Pepper, banana, raw
  '11977', // Peppers, serrano, raw
  '11979', // Peppers, jalapeno, raw
  '11981', // Peppers, hungarian, raw
  '11994', // Broccoli, chinese, raw
  '16002', // Beans, adzuki, mature seeds, ckd, bld, wo/salt
  '16020', // Beans, cranberry (roman), mature seeds, ckd, bld, wo/salt
  '16023', // Beans, french, mature seeds, ckd, bld, wo/salt
  '16025', // Beans, great northern, mature seeds, ckd, bld, wo/salt
  '16028', // Beans, kidney, all types, mature seeds, ckd, bld, wo/salt
  '16031', // Beans, kidney, california red, mature seeds, ckd, bld, wo/salt
  '16036', // Beans, kidney, royal red, mature seeds, ckd, bld, wo/salt
  '16038', // Beans, navy, mature seeds, ckd, bld, wo/salt
  '16041', // Beans, pink, mature seeds, ckd, bld, wo/salt
  '16043', // Beans, pinto, mature seeds, ckd, bld, wo/salt
  '16046', // Beans, sml white, mature seeds, ckd, bld, wo/salt
  '16048', // Beans, yel, mature seeds, ckd, bld, wo/salt
  '16050', // Beans, white, mature seeds, ckd, bld, wo/salt
  '16053', // Broadbeans (fava bns), mature seeds, ckd, bld, wo/salt
  '16061', // Cowpeas, catjang, mature seeds, ckd, bld, wo/salt
  '16063', // Cowpeas, common (blkeyes, crwdr, sthrn), mture, ckd, bld, wo/salt
  '16068', // Hyacinth bns, mature seeds, ckd, bld, wo/salt
  '16072', // Lima bns, lrg, mature seeds, ckd, bld, wo/salt
  '16075', // Lima bns, thin seeded (baby), mature seeds, ckd, bld, wo/salt
  '16079', // Mothbeans, mature seeds, ckd, bld, wo/salt
  '16084', // Mungo bns, mature seeds, ckd, bld, wo/salt
  '16086', // Peas, split, mature seeds, ckd, bld, wo/salt
  '16102', // Pigeon peas (red gm), mature seeds, ckd, bld, wo/salt
  '16134', // Yardlong bns, mature seeds, ckd, bld, wo/salt
  '16302', // Beans, adzuki, mature sd, ckd, bld, w/salt
  '16315', // Beans, black, mature seeds, ckd, bld, w/salt
  '16320', // Beans, cranberry (roman), mature seeds, ckd, bld, w/salt
  '16323', // Beans, french, mature seeds, ckd, bld, w/salt
  '16325', // Beans, great northern, mature seeds, ckd, bld, w/salt
  '16328', // Beans, kidney, all types, mature seeds, ckd, bld, w/salt
  '16331', // Beans, kidney, california red, mature seeds, ckd, bld, w/salt
  '16333', // Beans, kidney, red, mature seeds, ckd, bld, w/salt
  '16338', // Beans, navy, mature seeds, ckd, bld, w/salt
  '16341', // Beans, pink, mature seeds, ckd, bld, w/salt
  '16343', // Beans, pinto, mature seeds, ckd, bld, w/salt
  '16346', // Beans, sml white, mature seeds, ckd, bld, w/salt
  '16348', // Beans, yel, mature seeds, ckd, bld, w/salt
  '16353', // Broadbeans (fava bns), mature seeds, ckd, bld, w/salt
  '16357', // Chickpeas, mature seeds, ckd, bld, w/salt
  '16361', // Cowpeas, catjang, mature seeds, ckd, bld, w/salt
  '16363', // Cowpeas, common, mature seeds, ckd, bld, w/salt
  '16368', // Hyacinth bns, mature seeds, ckd, bld, w/salt
  '16370', // Lentils, mature seeds, ckd, bld, w/salt
  '16372', // Lima bns, lrg, mature seeds, ckd, bld, w/salt
  '16375', // Lima bns, thin seeded (baby), mature seeds, ckd, bld, w/salt
  '16379', // Mothbeans, mature seeds, ckd, bld, w/salt
  '16381', // Mung bns, mature seeds, ckd, bld, w/salt
  '16384', // Mungo bns, mature seeds, ckd, bld, w/salt
  '16386', // Peas, split, mature seeds, ckd, bld, w/salt
  '16402', // Pigeon peas (red gm), mature seeds, ckd, bld, w/salt
};
