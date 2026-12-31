import unittest
from compare_ocr_fields import compare, differences


class ComparisonTest(unittest.TestCase):
    def test_equal_and_scalar_types(self):
        self.assertEqual(differences({'v': 1}, {'v': 1}), [])
        self.assertEqual(len(differences({'v': 1}, {'v': 1.0})), 1)

    def test_missing_is_not_null(self):
        self.assertTrue(differences({}, {'v': None})[0]['before_missing'])

    def test_every_requested_field_is_reported(self):
        fields=['article_code','requested_quantity','expiry_date','batch_number','requires_review',
                'raw_expiry_batch','name','unit_raw','difference','raw_fields']
        old={'products':[{field: 1 for field in fields}]}
        new={'products':[{field: 2 for field in fields}]}
        report=compare(old,new)
        self.assertEqual(report['difference_count'],len(fields))
        self.assertFalse(report['critical_fields_equal'])

    def test_added_product_is_critical(self):
        report=compare({'products':[]},{'products':[{'requested_quantity':1}]})
        self.assertFalse(report['critical_fields_equal'])

    def test_raw_text_and_extra_metadata_are_not_ignored(self):
        delta=differences({'raw_text':['a'],'processing_seconds':1},{'raw_text':['b'],'processing_seconds':2,'extra':True})
        self.assertEqual(len(delta),3)
        self.assertEqual(differences({'a/b':1},{'a/b':2})[0]['path'],'/a~1b')

    def test_invalid_products_schema_is_not_critical_equal(self):
        report=compare({'products':[{'requested_quantity':1}]},{'products':None})
        self.assertFalse(report['critical_fields_equal'])
        self.assertFalse(report['candidate_products_schema_valid'])

    def test_invalid_quantity_is_reported_without_hiding_difference(self):
        report=compare({'products':[{'requested_quantity':1}]},{'products':[{'requested_quantity':'wrong'}]})
        self.assertFalse(report['critical_fields_equal'])
        self.assertIsNone(report['candidate_aggregate']['requested_quantity'])


if __name__=='__main__':unittest.main()
